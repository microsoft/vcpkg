# Using Aeron from vcpkg

This file is installed as `share/aeron/usage`.

## Contents

1. [CMake integration](#1-cmake-integration)
2. [How 32-bit and 64-bit processes fit together](#2-how-32-bit-and-64-bit-processes-fit-together)
3. [Large-address-aware x86 executables](#3-large-address-aware-x86-executables)
4. [Building the same code for x86 and x64](#4-building-the-same-code-for-x86-and-x64)
5. [C example that runs unchanged on x86 and x64](#5-c-example-that-runs-unchanged-on-x86-and-x64)
6. [C++ wrapper example](#6-c-wrapper-example)
7. [IPC examples (same host, x86 and x64 together)](#7-ipc-examples-same-host-x86-and-x64-together)
8. [Minimum and maximum settings for x86/x64 interchange](#8-minimum-and-maximum-settings-for-x86x64-interchange)
9. [Static libraries versus DLLs](#9-static-libraries-versus-dlls)
10. [Tested x86 and x64 interoperability](#10-tested-x86-and-x64-interoperability)
11. [What a failed x86 mapping looks like](#11-what-a-failed-x86-mapping-looks-like)
12. [Dos and don'ts for x86 and x64 interoperability](#12-dos-and-donts-for-x86-and-x64-interoperability)
13. [Performance measurements](#13-performance-measurements)
    - [13.1 Throughput by message size](#131-throughput-by-message-size)
    - [13.2 Throughput by publish method](#132-throughput-by-publish-method)
    - [13.3 Round-trip latency](#133-round-trip-latency)
    - [13.4 What the measurements show](#134-what-the-measurements-show)
14. [Checklist](#14-checklist)

## 1. CMake integration

```cmake
find_package(aeron CONFIG REQUIRED)

add_executable(main main.cpp)
target_link_libraries(main PRIVATE aeron::aeron)
```

For the C++ wrapper, also link `aeron::aeron_client_wrapper`.

On Windows, Aeron is always installed as static libraries, whichever triplet you
choose. See section 9 for static versus DLL behavior. The packaged `aeronmd` and
`aeronmd_s` executables are in `tools/aeron`.

## 2. How 32-bit and 64-bit processes fit together

x86 and x64 processes can share one media driver, one CnC file and the same
streams when all of them use the same Aeron version and the same `aeron.dir`.
The shared-memory and UDP formats do not depend on pointer size.

```mermaid
flowchart TB
    subgraph host["One host, one aeron.dir"]
        driver["Media driver aeronmd<br/>prefer x64<br/>maps every log it hosts"]
        cnc[("CnC file and log buffers<br/>shared memory")]
        pub64["x64 client<br/>publisher<br/>64-bit pointers"]
        sub32["x86 client<br/>subscriber<br/>2 GiB address space"]
        laa32["x86 client<br/>large-address-aware<br/>4 GiB address space"]
        driver --- cnc
        pub64 --- cnc
        sub32 --- cnc
        laa32 --- cnc
    end
    remote["Remote hosts"] <-->|UDP streams| driver
```

The only difference is address space. Each process maps every log buffer it
uses as one contiguous view of `3 x term length + 4 KiB`.

```mermaid
flowchart LR
    subgraph log["One log buffer, mapped as one contiguous region"]
        direction LR
        t0["term 0"] --- t1["term 1"] --- t2["term 2"] --- meta["metadata<br/>4 KiB"]
    end
    log --> size["size = 3 x term-length + 4 KiB"]
```

| Term length | Mapped per log | Logs that fit in 2 GiB (x86) | in 4 GiB (x86 LAA) |
|-------------|----------------|------------------------------|--------------------|
| 64 KiB      | ~192 KiB       | thousands                    | thousands          |
| 1 MiB       | ~3 MiB         | ~600                         | ~1300              |
| 16 MiB (UDP default) | ~48 MiB | ~40                        | ~85                |
| 64 MiB (IPC default) | ~192 MiB | ~10                       | ~21                |
| 1 GiB       | ~3 GiB         | not supported                | not supported      |

These counts are upper bounds. Heap, stacks and DLLs also consume address
space, so keep real usage well below them.

### Rules for mixed deployments

- Prefer an x64 media driver.
- Cap `term-length` for every stream that an x86 process publishes, receives or
  hosts. Use the URI parameter, `aeron.term.buffer.length` or
  `aeron.ipc.term.buffer.length`. The publication URI or the publishing driver
  chooses the term length; receiving drivers and subscribers use the sender's.
- Keep the total log size mapped by each x86 process well below 2 GiB, or well
  below 4 GiB when the executable is large-address-aware on 64-bit Windows.
- Close a subscription or publication whose log mapping fails with
  `MapViewOfFileEx failed`. Otherwise a failed x86 subscriber can hold back the
  publisher.
- Access shared 64-bit counters with Aeron's acquire, release or atomic
  functions. Plain dereferences, `*_plain` functions, `getWeak` and `setWeak`
  are not atomic in x86 processes.

## 3. Large-address-aware x86 executables

The packaged `aeronmd` and `aeronmd_s` are large-address-aware. To let your own
x86 executable use addresses above 2 GiB on 64-bit Windows:

```cmake
if(MSVC AND CMAKE_SIZEOF_VOID_P EQUAL 4)
    target_link_options(main PRIVATE /LARGEADDRESSAWARE)
endif()
```

This applies to the whole process, including any DLLs it loads, so all
code in the process must support such addresses. It does not enlarge the
largest contiguous mapping or provide more address space on 32-bit Windows.

## 4. Building the same code for x86 and x64

Install the same port version for each architecture and pick the triplet at
configure time. The source does not change.

```powershell
vcpkg install aeron:x86-windows-static aeron:x64-windows-static

cmake -S . -B build-x86 -A Win32 `
  -DCMAKE_TOOLCHAIN_FILE=$env:VCPKG_ROOT/scripts/buildsystems/vcpkg.cmake `
  -DVCPKG_TARGET_TRIPLET=x86-windows-static

cmake -S . -B build-x64 -A x64 `
  -DCMAKE_TOOLCHAIN_FILE=$env:VCPKG_ROOT/scripts/buildsystems/vcpkg.cmake `
  -DVCPKG_TARGET_TRIPLET=x64-windows-static
```

The CMake file below builds an application that works with either:

```cmake
cmake_minimum_required(VERSION 3.20)
project(aeron_demo C CXX)

find_package(aeron CONFIG REQUIRED)

add_executable(demo main.c)
target_link_libraries(demo PRIVATE aeron::aeron)

# Only 32-bit MSVC builds need the extra address space.
if(MSVC AND CMAKE_SIZEOF_VOID_P EQUAL 4)
    target_link_options(demo PRIVATE /LARGEADDRESSAWARE)
endif()
```

Start the driver once, then run any mix of x86 and x64 clients against it:

```powershell
$env:AERON_DIR = "C:\aeron-shared"

# x64 driver with x86-safe term lengths
tools\aeron\aeronmd.exe `
  -Daeron.dir=$env:AERON_DIR `
  -Daeron.term.buffer.length=16777216 `
  -Daeron.ipc.term.buffer.length=16777216

build-x86\Release\demo.exe sub
build-x64\Release\demo.exe pub
```

## 5. C example that runs unchanged on x86 and x64

```c
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "aeronc.h"

#define STREAM_ID 1001
/* A 16 MiB term keeps each log at about 48 MiB, which an x86 process can map. */
#define CHANNEL "aeron:udp?endpoint=localhost:40123|term-length=16m"

static void on_message(void *clientd, const uint8_t *buffer, size_t length,
                       aeron_header_t *header)
{
    (void)clientd;
    (void)header;
    printf("received %zu bytes: %.*s\n", length, (int)length, (const char *)buffer);
}

static int fail(const char *what)
{
    fprintf(stderr, "%s failed: (%d) %s\n", what, aeron_errcode(), aeron_errmsg());
    return EXIT_FAILURE;
}

int main(int argc, char **argv)
{
    int publish = argc > 1 && strcmp(argv[1], "pub") == 0;
    const char *dir = getenv("AERON_DIR");

    printf("running as %zu-bit process\n", sizeof(void *) * 8);

    aeron_context_t *context = NULL;
    aeron_t *aeron = NULL;

    if (aeron_context_init(&context) < 0)
    {
        return fail("aeron_context_init");
    }
    if (dir != NULL)
    {
        aeron_context_set_dir(context, dir);
    }
    if (aeron_init(&aeron, context) < 0 || aeron_start(aeron) < 0)
    {
        return fail("aeron_init/aeron_start");
    }

    if (publish)
    {
        aeron_async_add_publication_t *async = NULL;
        aeron_publication_t *publication = NULL;

        if (aeron_async_add_publication(&async, aeron, CHANNEL, STREAM_ID) < 0)
        {
            return fail("aeron_async_add_publication");
        }
        while (publication == NULL)
        {
            if (aeron_async_add_publication_poll(&publication, async) < 0)
            {
                return fail("aeron_async_add_publication_poll");
            }
        }

        const char *message = "hello from aeron";
        int64_t result;
        while ((result = aeron_publication_offer(
                   publication, (const uint8_t *)message, strlen(message), NULL, NULL)) < 0)
        {
            /* back pressure or not connected yet: retry */
        }
        printf("offered, new position %lld\n", (long long)result);
        aeron_publication_close(publication, NULL, NULL);
    }
    else
    {
        aeron_async_add_subscription_t *async = NULL;
        aeron_subscription_t *subscription = NULL;

        if (aeron_async_add_subscription(
                &async, aeron, CHANNEL, STREAM_ID, NULL, NULL, NULL, NULL) < 0)
        {
            return fail("aeron_async_add_subscription");
        }
        while (subscription == NULL)
        {
            if (aeron_async_add_subscription_poll(&subscription, async) < 0)
            {
                return fail("aeron_async_add_subscription_poll");
            }
        }

        int received = 0;
        while (received == 0)
        {
            received = aeron_subscription_poll(subscription, on_message, NULL, 10);
        }
        aeron_subscription_close(subscription, NULL, NULL);
    }

    aeron_close(aeron);
    aeron_context_close(context);
    return EXIT_SUCCESS;
}
```

The UDP exchange between an x64 publisher and an x86 subscriber looks like this:

```mermaid
sequenceDiagram
    participant P as x64 publisher
    participant PD as Publisher driver
    participant SD as Subscriber driver
    participant S as x86 subscriber
    S->>SD: add subscription
    P->>PD: add publication (term-length=16m)
    PD-->>P: publication ready
    PD->>SD: SETUP frame (term length, MTU, stream id)
    SD->>SD: check term length is 64 KiB to 1 GiB
    SD-->>S: image available, map 48 MiB log
    P->>PD: offer(message) writes into the term
    PD->>SD: DATA frames over UDP
    SD->>S: frames written into the image log
    S->>S: poll() delivers the fragment
    SD-->>PD: status message with receiver window
```

If a mapping fails on x86, `aeron_errmsg()` contains `MapViewOfFileEx failed`.
Close that publication or subscription and use a smaller `term-length`:

```mermaid
flowchart TD
    A["Add publication or subscription"] --> B{"Mapping succeeds?"}
    B -->|yes| C["Use the stream"]
    B -->|no: MapViewOfFileEx failed| D["Close it, otherwise the publisher<br/>can be held back by this subscriber"]
    D --> E["Lower term-length or free other logs"]
    E --> A
```

## 6. C++ wrapper example

Link `aeron::aeron_client_wrapper` as well as `aeron::aeron`.

```cpp
#include <Aeron.h>

#include <cstdint>
#include <iostream>
#include <string>
#include <thread>

int main()
{
    const std::string channel = "aeron:udp?endpoint=localhost:40123|term-length=16m";
    constexpr std::int32_t streamId = 1001;

    std::cout << "running as " << sizeof(void *) * 8 << "-bit process\n";

    aeron::Context context;
    if (const char *dir = std::getenv("AERON_DIR"))
    {
        context.aeronDir(dir);
    }
    auto client = aeron::Aeron::connect(context);

    const std::int64_t id = client->addPublication(channel, streamId);
    auto publication = client->findPublication(id);
    while (!publication)
    {
        std::this_thread::yield();
        publication = client->findPublication(id);
    }

    const std::string text = "hello from the C++ wrapper";
    aeron::concurrent::AtomicBuffer buffer(
        reinterpret_cast<std::uint8_t *>(const_cast<char *>(text.data())),
        static_cast<aeron::util::index_t>(text.size()));

    while (publication->offer(buffer) < 0)
    {
        std::this_thread::yield();
    }
    return 0;
}
```

## 7. IPC examples (same host, x86 and x64 together)

An IPC channel needs no network. The publisher and the subscriber map the same
log file under `aeron.dir`, so an x86 process and an x64 process can exchange
messages through it. IPC terms default to 64 MiB (about 192 MiB mapped per log),
so always set a smaller `term-length` when an x86 process is involved.

```mermaid
flowchart LR
    pub["x64 publisher"] -->|offer| log[("shared log<br/>in aeron.dir")]
    log -->|poll| sub["x86 subscriber"]
    driver["media driver aeronmd<br/>creates and owns the log"] -.- log
```

Message flow for an IPC stream between an x64 publisher and an x86 subscriber:

```mermaid
sequenceDiagram
    participant P as x64 publisher
    participant D as Media driver
    participant S as x86 subscriber
    S->>D: add subscription (aeron:ipc, stream 2001)
    P->>D: add publication (aeron:ipc, term-length=16m)
    D->>D: create log file, 3 x 16 MiB + 4 KiB
    D-->>P: publication ready, log file name
    D-->>S: image available, log file name
    P->>P: map log (fits in 64-bit space)
    S->>S: map log (about 48 MiB, fits in 2 GiB)
    loop until the subscriber has a message
        P->>P: offer(message) writes into the log
        S->>S: poll() reads from the log
    end
    Note over P,S: no copy through the driver and no network
    S->>D: close subscription
    P->>D: close publication
```

In the C example from section 5, replace the channel and everything else stays
the same:

```c
#define CHANNEL "aeron:ipc?term-length=16m"
```

A publisher that is not connected yet gets `AERON_PUBLICATION_NOT_CONNECTED`
(-1) from `aeron_publication_offer`. Retry until a subscriber has attached. The
loop in section 5 already does that.

To set the default for all IPC streams on the driver instead of in each URI:

```powershell
tools\aeron\aeronmd.exe -Daeron.dir=C:\aeron-shared -Daeron.ipc.term.buffer.length=16777216
```

C++ wrapper with an IPC channel, publishing and receiving in one process:

```cpp
#include <Aeron.h>

#include <cstdint>
#include <iostream>
#include <string>
#include <thread>

int main()
{
    const std::string channel = "aeron:ipc?term-length=16m";
    constexpr std::int32_t streamId = 2001;

    aeron::Context context;
    if (const char *dir = std::getenv("AERON_DIR"))
    {
        context.aeronDir(dir);
    }
    auto client = aeron::Aeron::connect(context);

    const std::int64_t subId = client->addSubscription(channel, streamId);
    const std::int64_t pubId = client->addPublication(channel, streamId);

    auto subscription = client->findSubscription(subId);
    auto publication = client->findPublication(pubId);
    while (!subscription || !publication)
    {
        std::this_thread::yield();
        if (!subscription) { subscription = client->findSubscription(subId); }
        if (!publication) { publication = client->findPublication(pubId); }
    }

    std::string text = "hello over ipc";
    aeron::concurrent::AtomicBuffer buffer(
        reinterpret_cast<std::uint8_t *>(&text[0]),
        static_cast<aeron::util::index_t>(text.size()));

    while (publication->offer(buffer) < 0)
    {
        std::this_thread::yield();
    }

    int received = 0;
    while (received == 0)
    {
        received = subscription->poll(
            [](const aeron::concurrent::AtomicBuffer &data, aeron::util::index_t offset,
               aeron::util::index_t length, const aeron::Header &)
            {
                std::cout << std::string(
                    reinterpret_cast<const char *>(data.buffer()) + offset,
                    static_cast<std::size_t>(length)) << "\n";
            },
            10);
    }
    return 0;
}
```

Run an x86 and an x64 build of the C example against the same driver with
`aeron:ipc` to check the interoperability on your machine:

```powershell
build-x64\Release\demo.exe sub
build-x86\Release\demo.exe pub
```

## 8. Minimum and maximum settings for x86/x64 interchange

These limits come from the Aeron 1.54.4 sources. They are identical for x86 and
x64, so a stream that stays inside them works in both. The x86 column is the
extra constraint that comes from the 32-bit address space.

| Setting | Minimum | Maximum | Default | x86 guidance |
|---------|---------|---------|---------|--------------|
| `term-length` (URI), `aeron.term.buffer.length` | 64 KiB | 1 GiB | 16 MiB | at most 128 MiB (see below) |
| `aeron.ipc.term.buffer.length` | 64 KiB | 1 GiB | 64 MiB | at most 128 MiB (see below) |
| Term length rule | power of two | power of two | | |
| `mtu` (URI), `aeron.mtu.length`, `aeron.ipc.mtu.length` | larger than the 32-byte data header | 65504 bytes | 1408 | same on both |
| `aeron.file.page.size` | 4 KiB | 1 GiB | 4 KiB | keep 4 KiB, which is the default |
| Largest single message | | min(term length / 8, 16 MiB) | | same on both |
| Partitions per log | 3 | 3 | 3 | mapped size = 3 x term + 4 KiB metadata |

Notes:

- A term length below 64 KiB, above 1 GiB, or not a power of two is rejected
  with an error, so a value that is valid on x64 can still fail on x86 only
  because of address space. A receiving driver also ignores a stream whose
  setup frame advertises a term length outside 64 KiB to 1 GiB.
- Every log is mapped as one contiguous region of `3 x term length + 4 KiB`.
  A 1 GiB term needs about 3 GiB, so an x86 process cannot map it. The 128 MiB
  ceiling in the table is a conservative recommendation of this port, not an
  Aeron limit: in the test below a single log with a 512 MiB term mapped fine
  in an x86 subscriber, but several such logs in one process will not. The
  failure is silent on the client side (see section 11).
- The sender's term length wins. The x64 side must therefore be configured
  with an x86-safe term length for every stream that an x86 process subscribes
  to, not only for the streams the x86 process publishes.
- Messages larger than the term length divided by 8 are rejected, so choosing a
  small term also lowers the largest message you can send. A 64 KiB term allows
  8 KiB messages.
- The MTU applies per stream and is unrelated to pointer size. Use the same
  value on the publisher and the subscriber, and keep it at or below 65504
  bytes. Values above your network path MTU cause IP fragmentation.
- Budget the whole process: `sum(3 x term length + 4 KiB)` over all
  publications, subscriptions and images, plus heap, stacks and DLLs, must stay
  below 2 GiB (4 GiB with `/LARGEADDRESSAWARE` on 64-bit Windows).

Use this decision flow to choose a term length for a stream:

```mermaid
flowchart TD
    A["New stream"] --> B{"Does an x86 process<br/>publish, receive or host it?"}
    B -->|no| C["Defaults are fine<br/>16 MiB UDP, 64 MiB IPC"]
    B -->|yes| D["Pick a power of two<br/>from 64 KiB to 128 MiB"]
    D --> E{"Largest message<br/>at most term / 8?"}
    E -->|no| F["Raise term-length<br/>or split the message"]
    F --> D
    E -->|yes| G{"Sum of 3 x term + 4 KiB over<br/>all logs below 2 GiB?<br/>4 GiB if large-address-aware"}
    G -->|no| H["Lower term-length<br/>or use fewer streams"]
    H --> D
    G -->|yes| I["Set term-length in the URI<br/>or in aeronmd properties"]
```

Safe starting configuration for a mixed deployment:

```powershell
tools\aeron\aeronmd.exe `
  -Daeron.dir=C:\aeron-shared `
  -Daeron.term.buffer.length=16777216 `
  -Daeron.ipc.term.buffer.length=16777216 `
  -Daeron.mtu.length=1408 `
  -Daeron.ipc.mtu.length=1408
```

## 9. Static libraries versus DLLs

On Windows this port supports static libraries only. It does not ship an Aeron
DLL for x86 or x64.

| Triplet | Aeron libraries | C runtime (CRT) | `aeronmd.exe` |
|---------|-----------------|-----------------|---------------|
| `x86-windows`, `x64-windows` (dynamic triplets) | static `.lib` files | dynamic (`/MD`) | smaller, needs the VC++ runtime DLLs |
| `x86-windows-static-md`, `x64-windows-static-md` | static `.lib` files | dynamic (`/MD`) | same as above |
| `x86-windows-static`, `x64-windows-static` | static `.lib` files | static (`/MT`) | larger, self-contained |

```mermaid
flowchart LR
    T1["x86-windows<br/>x64-windows"] --> CRT1["dynamic CRT /MD"]
    T2["x86-windows-static-md<br/>x64-windows-static-md"] --> CRT1
    T3["x86-windows-static<br/>x64-windows-static"] --> CRT2["static CRT /MT"]
    CRT1 --> LIB["static Aeron .lib files<br/>no Aeron DLL"]
    CRT2 --> LIB
    LIB --> EXE["linked into your executable"]
```

I installed `x86-windows` and `x86-windows-static` and checked that the install
tree has no `.dll` in either case. A dynamic triplet
therefore changes only the CRT, not how Aeron is linked.

What this means for interchangeable x86 and x64 use:

- Behavior and wire format are identical for static and dynamic triplets. The
  limits in section 8 and the address-space rules do not depend on this choice.
- Each Aeron library is linked into the executable that uses it. Two modules in
  one process that each link Aeron get separate copies and separate client
  state, so link Aeron into one module (usually the executable) and share the
  `aeron_t` handle with the others.
- Match the CRT of your code to the triplet. Use the same triplet family for
  your own x86 and x64 builds, and do not mix `/MT` Aeron libraries with an
  `/MD` application or the reverse. When you use the vcpkg toolchain file, the
  triplet sets the CRT for you. If you configure the runtime yourself, use:

  ```cmake
  # for x86-windows-static and x64-windows-static
  set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
  # for all other Windows triplets
  set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreadedDLL$<$<CONFIG:Debug>:Debug>")
  ```

- `/LARGEADDRESSAWARE` is a property of the executable, so it covers the static
  Aeron code in it. Set it on your own x86 executable as described in section 3.
- The packaged `aeronmd.exe` and `aeronmd_s.exe` are linked statically against
  Aeron and are large-address-aware in every triplet.
- The CMake targets `aeron::aeron`, `aeron::aeron_static`, `aeron::aeron_driver`
  and `aeron::aeron_driver_static` are all `STATIC IMPORTED` and resolve to
  static `.lib` files. Their link interface already adds `ws2_32`, `Iphlpapi`
  and `Psapi`.
- On non-Windows platforms the port does not restrict the linkage, so a
  dynamic build can produce shared libraries. This behavior is not covered by
  this document.

## 10. Tested x86 and x64 interoperability

These results were measured with the packaged x86 and x64 `aeronmd.exe` and the C
client from section 5, built with this port (`x86-windows-static` and
`x64-windows-static`) on 64-bit Windows with Aeron 1.54.4. Each test sent
2000 messages of 1000 bytes (unless stated) and checked every byte on receipt.
"Sub x86" means the subscriber was a 32-bit process.

| Test | Result |
|------|--------|
| IPC, 16 MiB term: x64 pub to x86 sub, x86 pub to x64 sub, with an x64 driver and with an x86 driver | pass in all 4 combinations |
| UDP (localhost), 16 MiB term: the same 4 combinations | pass in all 4 combinations |
| IPC and UDP, minimum term 64 KiB, 500 messages of 8192 bytes (the largest message allowed for that term) | pass |
| IPC, term 32 KiB (below the minimum) | publication rejected with a generic error |
| IPC, term 100000 (not a power of two) | publication rejected with a generic error |
| IPC, x64 pub to x86 sub, terms 128 MiB, 256 MiB, 512 MiB | pass, with and without `/LARGEADDRESSAWARE` |
| UDP, x64 pub to x86 sub, terms 128 MiB and 512 MiB | pass, with and without `/LARGEADDRESSAWARE` |
| IPC and UDP, x64 pub to x86 sub, term 1 GiB (the maximum) | x64 publisher succeeds, x86 subscriber never receives data |
| UDP, mtu 65504 (the maximum), 200 messages of 60000 bytes | pass |
| UDP, default mtu 1408, 200 messages of 100000 bytes (fragmented, reassembled with `aeron_fragment_assembler`) | pass |
| Full-content check, IPC and UDP, x64 and x86 driver, all 4 pub/sub combinations (16 combinations): 3000 messages (IPC) or 500 messages (UDP) of 36 bytes up to 2 MiB, including 1376, 1377 (the fragmentation boundary) and the 2 MiB maximum. Each message carries a sequence number, `INT64_MIN`, `INT64_MAX`, -1 and a 64-bit pattern, a double, a length, pseudo-random bytes and a 64-bit checksum. The receiver regenerates and compares every byte and checks the sequence is gapless | pass in all 16 combinations, 0 mismatches, 0 gaps |

The full-content check proves that 64-bit integers, doubles and all payload bytes survive
a 32-bit/64-bit exchange unchanged. Note that Aeron moves bytes; the layout of your own
messages is your responsibility (see the dos and don'ts below), and the test used fixed-width types
with `memcpy`.

Not covered by these tests: several large logs mapped in one x86 process at the
same time, 4 GiB total, other operating systems, and subscribers that join in
the middle of a stream.

## 11. What a failed x86 mapping looks like

With a 1 GiB term, the x86 subscriber is created successfully and then never
receives anything, while the x64 publisher keeps working and sees no error.
The only sign is an error printed by the x86 process:

```
ERROR: (11): (8) Not enough memory resources are available to process this command.
[aeron_mmap, aeron_fileutil.c:89] MapViewOfFileEx failed
[aeron_raw_log_map_existing, aeron_fileutil.c:1350] filename: ...\images\5.logbuffer
```

Always install an error handler on the x86 side, add a receive timeout, and
treat a subscription that stays empty as failed. In the C client use
`aeron_context_set_error_handler`.

## 12. Dos and don'ts for x86 and x64 interoperability

These come from the limits in section 8 and the tests in sections 10 and 11.

| Do | Don't |
|----|-------|
| Use one Aeron version, one `aeron.dir` and one media driver for all x86 and x64 processes on a host. | Mix Aeron versions between the driver and clients, or give x86 and x64 processes different `aeron.dir` values. |
| Run an x64 media driver when you can. An x86 driver worked in all 16 MiB tests, but it maps every log it hosts. | Host many streams in an x86 driver with large terms. |
| Set `term-length` explicitly (URI, `aeron.term.buffer.length`, `aeron.ipc.term.buffer.length`) for every stream an x86 process publishes, receives or hosts. | Rely on the 64 MiB IPC default when an x86 process is involved. |
| Use a power of two between 64 KiB and 1 GiB. Stay at or below 128 MiB for x86 streams. | Use a term below 64 KiB or a value that is not a power of two. Both are rejected. |
| Remember the sender's term length wins, so cap it on the x64 publisher for streams that x86 subscribes to. | Assume an x86 subscriber can choose its own smaller term for a stream published by x64. |
| Keep each message at or below `min(term / 8, 16 MiB)`. A 64 KiB term allows 8192 bytes. | Offer larger messages and expect them to be sent. |
| Use `aeron_fragment_assembler` (C) or a fragment assembler (C++) when messages can exceed the MTU. | Treat each polled fragment as a whole message. |
| Keep the MTU at or below 65504 and the same on both ends. | Set an MTU above 65504 or above your network path MTU. |
| Budget the sum of `3 x term + 4 KiB` over all logs in an x86 process, plus heap, stacks and DLLs. Keep it well below 2 GiB, or 4 GiB with `/LARGEADDRESSAWARE`. | Use a 1 GiB term with any x86 process. It never receives data and gives no error to the publisher. |
| Install an error handler, add a receive timeout and treat a subscription that stays empty as failed on x86. | Wait forever on an x86 subscription. A failed mapping is reported only as `MapViewOfFileEx failed` in that process. |
| Close a publication or subscription whose mapping failed, then retry with a smaller term. | Keep a failed x86 subscriber alive. It can hold back the publisher. |
| Use Aeron's acquire, release or atomic functions for shared 64-bit counters. | Read or write shared 64-bit counters with plain dereferences, `*_plain`, `getWeak` or `setWeak` in x86 code. |
| Link `/LARGEADDRESSAWARE` on your own x86 executable if it needs more than 2 GiB. The packaged `aeronmd` already has it. | Assume it gives more address space on 32-bit Windows or a bigger contiguous mapping. |
| Use the same triplet family for your x86 and x64 builds, and match the CRT to it (`/MT` for `-static`, `/MD` otherwise). | Mix `/MT` Aeron libraries with an `/MD` application, or the reverse. |
| Link Aeron into one module of the process and share the `aeron_t` handle. | Link Aeron into several modules of one process and expect shared state. |
| Test every new term-length and MTU combination with an x86 subscriber before you deploy it. | Assume a value that works for x64 to x64 also works with x86. |

## 13. Performance measurements

All numbers below were measured on one machine (AMD Ryzen 7 PRO 5850U, Windows 11, loopback only) with the
`x86-windows-static` and `x64-windows-static` builds of this port, using a small C program that links
`aeron::aeron`. Every message is verified (length and first and last byte). Treat them as **relative
indications, not benchmarks**: each cell is a single run, the machine was not isolated, and there is no
tuning (default MTU 1408, 16 MiB term length, default idle strategy, busy-spinning pollers).

```mermaid
flowchart LR
    P["perf pub<br/>x86 or x64"] -- "offer / offerv / try_claim<br/>(shared or exclusive publication)" --> D(("aeronmd<br/>x64 or x86"))
    D -- "IPC: shared log<br/>UDP: localhost sockets" --> S["perf sub<br/>x86 or x64<br/>fragment assembler"]
    S -. "throughput = bytes / (last - first message time)" .- P
```

Throughput is measured on the subscriber. The message count is about 64 MiB of payload per run (20,000 to
500,000 messages, 2,000 for 1 MiB messages). Latency is an echo round trip (ping to pong and back) over two
streams, 20,000 samples after a 2,000-message warm-up, in microseconds.

### 13.1 Throughput by message size

Cells are MB/s (MiB/s), with thousand messages per second in parentheses. Columns are the publisher and
subscriber bitness. Messages above the MTU payload (1376 bytes) are fragmented and reassembled.

x64 driver, IPC:

| Size | 64/64 | 64/32 | 32/64 | 32/32 |
|---|---|---|---|---|
| 32 B | 591 (19,378k) | 455 (14,901k) | 419 (13,732k) | 437 (14,316k) |
| 256 B | 1,890 (7,740k) | 1,847 (7,566k) | 1,548 (6,340k) | 1,626 (6,659k) |
| 1400 B | 2,009 (1,505k) | 2,055 (1,539k) | 1,892 (1,417k) | 1,898 (1,422k) |
| 8 KiB | 3,757 (481k) | 3,675 (470k) | 3,356 (430k) | 3,591 (460k) |
| 64 KiB | 6,441 (103k) | 6,374 (102k) | 6,221 (100k) | 5,776 (92k) |
| 1 MiB | 5,117 (5.1k) | 6,060 (6.1k) | 6,346 (6.3k) | 6,543 (6.5k) |

x64 driver, UDP (loopback):

| Size | 64/64 | 64/32 | 32/64 | 32/32 |
|---|---|---|---|---|
| 32 B | 20 (662k) | 25 (811k) | 24 (787k) | 22 (728k) |
| 256 B | 54 (221k) | 64 (263k) | 60 (246k) | 49 (199k) |
| 1400 B | 50 (37.8k) | 51 (38.2k) | 50 (37.4k) | 67 (50.2k) |
| 8 KiB | 61 (7.8k) | 52 (6.7k) | 62 (7.9k) | 45 (5.7k) |
| 64 KiB | 39 (0.62k) | 39 (0.63k) | 39 (0.62k) | 37 (0.59k) |
| 1 MiB | 37 (0.04k) | 38 (0.04k) | 35 (0.04k) | 38 (0.04k) |

x86 driver, IPC:

| Size | 64/64 | 64/32 | 32/64 | 32/32 |
|---|---|---|---|---|
| 32 B (median of 5 runs) | 679 (22,250k) | 578 (18,940k) | 715 (23,420k) | 580 (19,020k) |
| 1400 B | 2,060 (1,543k) | 2,035 (1,524k) | 1,540 (1,154k) | 2,040 (1,528k) |
| 64 KiB | 6,298 (101k) | 5,698 (91k) | 5,209 (83k) | 6,009 (96k) |

x86 driver, UDP (loopback):

| Size | 64/64 | 64/32 | 32/64 | 32/32 |
|---|---|---|---|---|
| 32 B | 42 (1,375k) | 44 (1,453k) | 42 (1,389k) | 27 (873k) |
| 1400 B | 46 (34.7k) | 47 (35.3k) | 39 (28.9k) | 47 (35.1k) |
| 64 KiB | 48 (0.8k) | 52 (0.8k) | 59 (0.9k) | 48 (0.8k) |

The 32-byte IPC row for the x86 driver was first measured with a single run per cell, and three
cells (those with a 64-bit participant) came out at only about 60k messages per second. I repeated
that test 5 times per combination: all 20 runs were between 17.8 and 27.0 million messages per second,
with no slow runs. The first result was therefore a transient measurement artifact (the cause was not
identified), not an x86-driver problem. The row above shows the median of the repeated runs. Differences of
10 to 30 percent between the combinations remain within normal run-to-run variation at this message rate.

### 13.2 Throughput by publish method

1024-byte messages, x64 driver, MB/s. `offer` copies one buffer, `offerv` gathers two buffers, `claim` is
`try_claim` (zero-copy write into the log). `+x` means an exclusive publication.

IPC:

| Method | 64/64 | 64/32 | 32/64 | 32/32 |
|---|---|---|---|---|
| offer | 2,170 | 2,305 | 1,970 | 2,031 |
| offerv | 2,105 | 2,147 | 1,899 | 2,052 |
| claim | 2,105 | 2,050 | 1,916 | 1,785 |
| offer+x | 2,103 | 1,964 | 2,007 | 2,060 |
| offerv+x | 2,093 | 2,208 | 2,027 | 1,883 |
| claim+x | 2,070 | 2,080 | 2,105 | 2,058 |

UDP (loopback):

| Method | 64/64 | 64/32 | 32/64 | 32/32 |
|---|---|---|---|---|
| offer | 53 | 70 | 80 | 70 |
| offerv | 76 | 67 | 68 | 77 |
| claim | 65 | 71 | 87 | 80 |
| offer+x | 81 | 73 | 63 | 73 |
| offerv+x | 74 | 71 | 61 | 68 |
| claim+x | 92 | 67 | 63 | 74 |

### 13.3 Round-trip latency

Microseconds, echo round trip, `offer` on a shared publication. IPC and UDP are loopback on the same host.

| Driver | Channel | Size | pub/sub | p50 | p99 | p99.9 | max |
|---|---|---|---|---|---|---|---|
| x64 | ipc | 32 B | 64/64 | 13.9 | 24.5 | 36.9 | 165.9 |
| x64 | ipc | 32 B | 64/32 | 14.9 | 26.5 | 44.0 | 192.5 |
| x64 | ipc | 32 B | 32/64 | 16.3 | 39.4 | 76.3 | 181.9 |
| x64 | ipc | 32 B | 32/32 | 15.5 | 29.8 | 57.1 | 203.9 |
| x64 | ipc | 1400 B | 64/64 | 14.5 | 29.8 | 313.7 | 376.8 |
| x64 | ipc | 1400 B | 64/32 | 15.9 | 33.2 | 316.1 | 365.2 |
| x64 | ipc | 1400 B | 32/64 | 16.6 | 43.5 | 423.9 | 707.7 |
| x64 | ipc | 1400 B | 32/32 | 15.4 | 34.8 | 300.5 | 371.9 |
| x64 | udp | 32 B | 64/64 | 29.2 | 64.4 | 4009.2 | 4552.5 |
| x64 | udp | 32 B | 64/32 | 41.6 | 83.1 | 136.9 | 4011.5 |
| x64 | udp | 32 B | 32/64 | 53.8 | 85.3 | 115.7 | 4011.7 |
| x64 | udp | 32 B | 32/32 | 53.8 | 85.5 | 242.8 | 4316.0 |
| x64 | udp | 1400 B | 64/64 | 56.3 | 3496.3 | 4385.1 | 7023.6 |
| x64 | udp | 1400 B | 64/32 | 86.8 | 168.4 | 4351.8 | 4990.5 |
| x64 | udp | 1400 B | 32/64 | 85.9 | 147.8 | 4252.7 | 4917.7 |
| x64 | udp | 1400 B | 32/32 | 88.2 | 226.1 | 4646.9 | 5437.1 |
| x86 | ipc | 32 B | 64/64 | 14.3 | 26.2 | 50.4 | 180.1 |
| x86 | ipc | 32 B | 64/32 | 15.0 | 37.8 | 78.6 | 252.9 |
| x86 | ipc | 32 B | 32/64 | 15.2 | 28.2 | 92.1 | 208.8 |
| x86 | ipc | 32 B | 32/32 | 15.2 | 36.0 | 84.6 | 210.7 |
| x86 | ipc | 1400 B | 64/64 | 15.0 | 32.3 | 329.5 | 1135.0 |
| x86 | ipc | 1400 B | 64/32 | 16.0 | 38.3 | 358.7 | 550.7 |
| x86 | ipc | 1400 B | 32/64 | 15.0 | 34.7 | 349.1 | 457.4 |
| x86 | ipc | 1400 B | 32/32 | 17.2 | 44.6 | 406.0 | 548.0 |
| x86 | udp | 32 B | 64/64 | 26.1 | 3991.2 | 4518.7 | 35190.3 |
| x86 | udp | 32 B | 64/32 | 44.3 | 63.3 | 4041.4 | 4597.0 |
| x86 | udp | 32 B | 32/64 | 38.6 | 64.5 | 99.9 | 4586.1 |
| x86 | udp | 32 B | 32/32 | 47.2 | 93.4 | 4516.5 | 7993.0 |
| x86 | udp | 1400 B | 64/64 | 72.0 | 176.3 | 4309.3 | 4714.5 |
| x86 | udp | 1400 B | 64/32 | 78.3 | 3347.9 | 4401.7 | 4785.1 |
| x86 | udp | 1400 B | 32/64 | 71.9 | 1136.9 | 4685.4 | 5638.8 |
| x86 | udp | 1400 B | 32/32 | 76.9 | 3993.2 | 4520.8 | 4856.9 |

### 13.4 What the measurements show

- **Bitness of the client does not change the picture.** Within the noise of single runs, IPC and UDP
  results for 64/64, 64/32, 32/64 and 32/32 are the same order of magnitude, and every combination
  delivered every message intact. Differences of 10 to 20 percent between cells are not significant here.
- **The driver's bitness does not matter either**, so mixed x86/x64 setups need no performance workaround.
- **IPC is far faster than UDP on the same host**: 2 to 6 GB/s versus 20 to 90 MB/s, and about 15 us versus
  30 to 90 us median round-trip latency. Use IPC for same-host traffic.
- **Message size dominates throughput.** Small messages are limited by per-message cost (millions per
  second over IPC); large messages are limited by memory bandwidth (several GB/s over IPC). On UDP
  loopback in this setup, bytes per second stayed roughly flat at 40 to 90 MB/s, so it is not a
  guide to network performance.
- **Publish method makes no measurable difference** at 1 KiB. `try_claim` and exclusive publications can
  matter for larger messages or across real networks, but this test did not show it.
- **UDP tail latency has spikes of 4 ms or more** at p99.9 in most rows, regardless of bitness. IPC p99.9
  stays below 0.5 ms (except a single 1.1 ms maximum).

To reproduce: build a small program against `aeron::aeron` for x86 and x64 as in section 4, start
`aeronmd.exe` (from `tools/aeron`), and run publisher and subscriber processes of either bitness with the
same channel URI and stream id.

## 14. Checklist

```
[ ] Same Aeron version in the driver and every client, x86 or x64
[ ] Same aeron.dir for all processes on the host
[ ] x64 media driver where possible
[ ] term-length capped for every stream an x86 process touches
[ ] term-length is a power of two between 64 KiB and 128 MiB for x86 streams
[ ] mtu is at most 65504 and identical on both ends
[ ] x86 executables linked with /LARGEADDRESSAWARE if they need > 2 GiB
[ ] Shared counters read and written with Aeron's atomic helpers
[ ] Publications and subscriptions closed when a mapping fails
[ ] An error handler and a receive timeout on every x86 subscriber
```
