# Using Aeron from vcpkg

Guide for the x86-windows and x64-windows support in this port. It is not installed by the port.

## Contents

1. [CMake integration](#1-cmake-integration)
2. [How 32-bit and 64-bit processes fit together](#2-how-32-bit-and-64-bit-processes-fit-together)
3. [Large-address-aware x86 executables](#3-large-address-aware-x86-executables)
    - [3.1 Checking third-party x86 applications](#31-checking-third-party-x86-applications)
4. [Building the same code for x86 and x64](#4-building-the-same-code-for-x86-and-x64)
5. [C example that runs unchanged on x86 and x64](#5-c-example-that-runs-unchanged-on-x86-and-x64)
6. [C++ wrapper example](#6-c-wrapper-example)
7. [IPC examples (same host, x86 and x64 together)](#7-ipc-examples-same-host-x86-and-x64-together)
8. [Minimum and maximum settings for x86/x64 interchange](#8-minimum-and-maximum-settings-for-x86x64-interchange)
    - [8.1 Aeron trading service patterns](#81-aeron-trading-service-patterns)
    - [8.2 When to choose another messaging option](#82-when-to-choose-another-messaging-option)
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
15. [Complete upstream source-tree validation report](#15-complete-upstream-source-tree-validation-report)

## 1. CMake integration

```cmake
find_package(aeron CONFIG REQUIRED)

add_executable(main main.cpp)
target_link_libraries(main PRIVATE aeron::aeron)
```

For the C++ wrapper, also link `aeron::aeron_client_wrapper`.

On Windows, linkage follows the triplet: the standard `x86-windows` and
`x64-windows` triplets build shared Aeron libraries (DLLs), while `-static`
triplets build static libraries. Explicit `_static` CMake targets are also
available. See section 9 for runtime deployment details. The packaged
`aeronmd` and `aeronmd_s` executables are in `tools/aeron`.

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

| URI `term-length` value | Term length | Max message size | Mapped per log | Logs in 2 GiB (x86), theoretical | Logs in 4 GiB (x86 LAA), theoretical |
|-------------------------|-------------|------------------|----------------|----------------------------------|-------------------------------------|
| `64k` | 64 KiB | 8 KiB (8,192 B) | ~196 KiB | 10,699 | 21,399 |
| `128k` | 128 KiB | 16 KiB (16,384 B) | ~388 KiB | 5,405 | 10,810 |
| `256k` | 256 KiB | 32 KiB (32,768 B) | ~772 KiB | 2,716 | 5,433 |
| `512k` | 512 KiB | 64 KiB (65,536 B) | ~1.5 MiB | 1,361 | 2,723 |
| `1m` | 1 MiB | 128 KiB (131,072 B) | ~3 MiB | 681 | 1,363 |
| `2m` | 2 MiB | 256 KiB (262,144 B) | ~6 MiB | 341 | 682 |
| `4m` | 4 MiB | 512 KiB (524,288 B) | ~12 MiB | 170 | 341 |
| `8m` | 8 MiB | 1 MiB (1,048,576 B) | ~24 MiB | 85 | 170 |
| `16m` | 16 MiB (UDP default) | 2 MiB (2,097,152 B) | ~48 MiB | 42 | 85 |
| `32m` | 32 MiB | 4 MiB (4,194,304 B) | ~96 MiB | 21 | 42 |
| `64m` | 64 MiB (IPC default) | 8 MiB (8,388,608 B) | ~192 MiB | 10 | 21 |
| `128m` | 128 MiB | 16 MiB (16,777,216 B) | ~384 MiB | 5 | 10 |
| `256m` | 256 MiB | 16 MiB (16,777,216 B) | ~768 MiB | 2 | 5 |
| `512m` | 512 MiB | 16 MiB (16,777,216 B) | ~1.5 GiB | 1 | 2 |
| `1g` | 1 GiB | 16 MiB (16,777,216 B) | ~3 GiB | 0 | 1 |

The counts assume the entire nominal address space is available for raw logs:
they are arithmetic upper bounds, not usable capacity estimates. CnC, heaps,
stacks, DLLs, other mappings, and address-space fragmentation reduce the actual
number. A 1 GiB term's roughly 3 GiB mapping is not practical for x86 and has
failed in the interoperability tests; do not treat the theoretical 4 GiB
count as support guidance.

The maximum message size is `min(term length / 8, 16 MiB)`; these are protocol
limits, not recommended application payload sizes.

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

### 3.1 Checking third-party x86 applications

MetaTrader 4 (MT4) and TradeStation 10 are 32-bit Windows applications. Whether
an x86 application can use more than 2 GiB on 64-bit Windows depends on the
`LARGEADDRESSAWARE` flag in its executable:

| Application | Bitness | Large-address-aware status |
|-------------|---------|-----------------------------|
| MetaTrader 4 | 32-bit | Do not assume it is LAA. MT4 is distributed in broker-specific builds, and the flag must be checked on the actual `terminal.exe` in use. Until verified, plan for the usual 2 GiB address-space limit. |
| TradeStation 10 | 32-bit | A [TradeStation/MultiWalk technical note](https://multiwalk.net/knowledge-base/tradestation-multiwalk-runs-out-of-memory/) reports that the TradeStation executable inspected on the author's system was LAA. This is evidence for that executable, not confirmation of every TradeStation 10 build. Check the installed executable. |

Use the Visual Studio Developer Command Prompt to inspect the exact executable:

```powershell
dumpbin /headers "C:\path\to\terminal.exe" | findstr /i "machine application can handle large"
```

The `machine (x86)` header identifies a 32-bit executable; `Application can
handle large (>2GB) addresses` indicates LAA. Microsoft's
[/LARGEADDRESSAWARE documentation](https://learn.microsoft.com/en-us/cpp/build/reference/largeaddressaware-handle-large-addresses)
describes the flag and this `DUMPBIN /HEADERS` check. LAA permits up to 4 GiB
of user-mode virtual address space for a 32-bit process on 64-bit Windows; it
does not guarantee one large contiguous mapping.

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

### 8.1 Aeron trading service patterns

Aeron identifies a logical stream with a **Channel URI** (for example,
`aeron:udp` or `aeron:ipc`) and a **Stream ID**. The Stream ID is an
application-chosen 32-bit integer; a Subscription matches a Publication using
the same Channel and Stream ID. It is distinct from the **Session ID**, which
identifies a Publication session and its corresponding Image. In the C/C++ API
the type is `int32_t` (Java uses `int`), with a signed range of
`-2,147,483,648` through `2,147,483,647`. A **Publication** sends messages on
a Channel/Stream; a **Subscription** receives them. A connected Publication is
represented to a Subscription as an **Image**. The **Media Driver** manages
client connections and the transport. The patterns below are application
topologies built from these primitives, not turnkey broker features.

These patterns work with either DLL or static linkage. IPC and UDP are transport
choices, independent of how each process links Aeron. With a dynamic triplet,
make the Aeron DLLs from that triplet's `bin` directory available beside the
application or on `PATH`; this does not change the local Media Driver or
`aeron.dir` requirements.

Aeron transports application-defined messages; it does not prescribe trading
payload types. The pattern names below use Aeron's transport terms, such as
Publication, Subscription, Image, Stream, and Archive.

#### Identifiers and message path

The Channel URI describes the transport and its channel parameters, such as
`aeron:udp?endpoint=feed-host:40123` or `aeron:ipc`. The Stream ID is supplied
separately when creating a Publication or Subscription; Aeron uses the channel
and Stream ID to match them. A Publication has a Session ID for its publication
session. When that session is available to a Subscription, the consumer sees it
as an Image. The Media Driver manages the transport and Image lifecycle; the
Publication and Subscription clients write and read the log data.

```mermaid
flowchart LR
    URI["Channel URI<br/>transport and channel parameters"]
    SID["Stream ID<br/>application-chosen signed 32-bit value"]
    MATCH["Channel + Stream ID<br/>logical stream matching"]
    URI --> MATCH
    SID --> MATCH

    subgraph PUB["Publisher process"]
        PA["Publisher application"] --> P["Publication"]
        P --> PL["Publication raw log<br/>three rotating terms"]
    end
    subgraph CON["Consumer process"]
        I["Image<br/>one connected Publication session"]
        S["Subscription"]
        S --> CA["Consumer application<br/>polls fragments"]
        I --> S
    end
    MATCH --> P
    MATCH --> S
    P --> SESSION["Session ID<br/>identifies this Publication session"]
    SESSION --> I
    PL --> PMD["Media Driver"]
    PMD -->|UDP: transport frames| RMD["Receiving Media Driver"]
    RMD --> I
    PL -->|IPC: shared-memory log| I
```

In the diagram, `term-length` configures the size of each rotating log term.
The Publication's `offer` writes a message to its raw log. For UDP, the Media
Driver sends the logged data to the receiving Media Driver, which makes it
available in the consumer's Image. For IPC, the processes use the shared-memory
log. A message larger than the channel MTU may be delivered as multiple
fragments; the consumer can use a fragment assembler when it needs complete
messages.

This sequence shows both sides. The Publication and Subscription are registered
with their respective Media Drivers before the message exchange; a Subscription
can be registered before its Publication becomes available. For IPC, the
publishing and receiving roles use the same local Media Driver and shared-memory
log.

```mermaid
sequenceDiagram
    participant PA as Publisher application
    participant P as Publication
    participant PMD as Publishing Media Driver
    participant T as UDP transport
    participant RMD as Receiving Media Driver
    participant IMG as Image
    participant S as Subscription
    participant CA as Consumer application

    PA->>PMD: Register Publication (Channel URI, Stream ID)
    CA->>RMD: Register Subscription (Channel URI, Stream ID)
    Note over PMD,RMD: Channel and Stream ID match, and the Publication has a Session ID
    RMD-->>IMG: Image becomes available for the session

    loop Each application message
        PA->>P: offer(message)
        P->>P: Write to Publication raw log
        alt UDP
            PMD->>T: Send logged data (Stream ID, Session ID)
            T->>RMD: Deliver transport frames
            RMD->>IMG: Write received data to Image log
        else IPC
            P->>IMG: Message is available in shared-memory log
        end
        CA->>S: poll(fragmentHandler)
        S->>IMG: Read available fragments
        IMG-->>CA: Deliver one or more fragments
    end
```

| Aeron pattern and trading use case | Topology and implementation | Term-length guidance |
|---|---|---|
| Publication fan-out (one Publication delivers its Stream to multiple Subscriptions): market data, quotes, order-book deltas, and trade prints | Publish each feed or partition on a stable Channel/Stream ID. Each strategy, risk service, or dashboard creates its own Subscription and receives an Image. Use UDP multicast where supported, UDP unicast otherwise, or IPC for same-host consumers. Include sequence numbers and a snapshot/gap-recovery path. | 16 MiB per Stream is the UDP default and a practical mixed-bitness starting point. |
| Bidirectional Publication/Subscription pairs: order-entry commands and execution reports | Use one client-to-gateway Publication and a separate gateway-to-client Publication, with a Subscription at each receiving end. Partition by session or gateway; include request IDs and sequence numbers, and handle acknowledgements and bounded retries in the application. | 1 MiB per direction for small command messages; increase for bursts or larger messages. |
| Request/reply over paired Publications and Subscriptions: quote requests, pre-trade risk checks, and order acceptance | Build the request and response directions from separate Publication/Subscription pairs, usually on separate Streams. Put a correlation ID in each message; implement deadlines, retry policy, and idempotency. Aeron does not provide an RPC layer. | 1 MiB for each Stream is a reasonable starting point for small requests and replies. |
| Event fan-out (each interested Subscription receives the event Stream): fills, positions, limits, and reference-data updates | Publish each event category on a Channel/Stream and let each interested service subscribe independently. Use distinct Stream IDs for independently ordered feeds; ordering is per Stream, not global across Streams. | 1-4 MiB per Stream for low-to-moderate event volume; size for bursts. |
| Application-managed worker dispatch with Publications and Subscriptions: CPU-intensive pricing or risk calculations | A Publication with multiple Subscriptions broadcasts to each Subscription; it is not a competing-consumer queue. Route work through a dispatcher to worker-specific Publications/Streams, or partition work so each item has one owner. Add application-level retry and completion tracking. | 1 MiB per worker Stream to start. Count every worker Stream's mapped log in each process's address-space budget. |
| Aeron Archive recording and replay: audit capture, recovery, or historical analysis | With this port's optional `archive` feature, use the Archive client to record selected Channels and create replays. Keep sequence IDs and reconciliation logic in the application; Archive is not a transactional database or a broker-managed consumer group. | 16 MiB per recorded Stream is a practical starting point. Term length sets the live log size, not recording retention. |
| Redundant Publications and Subscriptions: redundant market-data feeds or active/standby gateways | Use independent Channels/Streams for the redundant paths. Include source and sequence IDs, detect gaps, and deduplicate or fail over in application logic; the Media Driver does not elect a leader or perform application-level failover. | 16 MiB per path to start. Budget each active path separately. |
| IPC Publication/Subscription Stream: same-host service-to-service communication | Use `aeron:ipc` with Publications and Subscriptions, and configure the Media Driver and clients to use the same Aeron directory. Each service creates its own client and receives its own Image. | 16 MiB per Stream when an x86 process participates; x64-only IPC defaults to 64 MiB. |
| Control Publication/Subscription Stream: heartbeat, limits, or service status | Use a small, separate Stream so liveness and control messages are isolated from market-data back pressure. Define expiry and recovery behavior at the application layer. | 64 KiB is the minimum valid term and suits small control messages; it permits messages up to 8 KiB. |
| All Aeron-supported term lengths | Any pattern in this table may use a valid term length, subject to message size and address-space limits. | 64 KiB, 128 KiB, 256 KiB, 512 KiB,<br>1 MiB, 2 MiB, 4 MiB, 8 MiB, 16 MiB,<br>32 MiB, 64 MiB, 128 MiB, 256 MiB, 512 MiB, 1 GiB. |

#### Mixing term lengths on one Media Driver

One Media Driver can host many Publications and Subscriptions with different
term lengths. The term length belongs to each Publication's raw log, not to the
driver:

- `aeron.term.buffer.length` (UDP) and `aeron.ipc.term.buffer.length` (IPC) are
  defaults. A Publication URI can override them with `term-length`, for example
  `aeron:udp?endpoint=host:40123|term-length=16m` or `aeron:ipc?term-length=1m`.
- A Subscription does not choose the term length. Over UDP the receiving driver
  takes it from the sender's setup frame; over IPC the subscriber maps the
  Publication's existing log. A `term-length` on a Subscription URI does not
  change the received Image.
- Publications with the same Channel, Stream ID, and Session ID share one log.
  A second add with a different term length is rejected. Use different Stream
  IDs or exclusive Publications when streams need different sizes.
- Each process maps `3 x term length + 4 KiB` for every log it uses. Budget the
  sum across all Streams, especially in x86 processes.
- Every term length must be a power of two from 64 KiB to 1 GiB. The maximum
  message size is per Stream: `min(term length / 8, 16 MiB)`.

Use the C/C++ publication and subscription APIs shown in sections 5-7. For
example, set the term in the channel URI:

```text
aeron:udp?endpoint=feed-host:40123|term-length=16m
aeron:ipc?term-length=1m
```

Term lengths must be powers of two from 64 KiB through 1 GiB. A raw log maps
approximately `3 x term length + 4 KiB` in each process that uses it, so a
1 MiB term is about 3 MiB per log and a 16 MiB term is about 48 MiB. For x86
processes, start conservatively and keep each term at or below the port's
128 MiB guidance; budget the sum of all logs, not just one stream. The sender's
term length applies to receivers, and the maximum message size is
`min(term length / 8, 16 MiB)`.

These are transport patterns, not guarantees of exactly-once delivery,
cross-stream ordering, transactional state changes, service discovery, or
consumer-group balancing. Add sequence numbers, idempotency, schema/version
handling, persistence, and recovery policies where the trading application
requires them.

### 8.2 When to choose another messaging option

Aeron is a good fit when low-latency Publication/Subscription Streams over
shared-memory IPC or UDP are central requirements and the application can own
its topology, Media Driver deployment, and recovery protocol. Consider another
option when its built-in service model better matches the requirement:

| Requirement | Possible fit | Trade-off |
|---|---|---|
| Lightweight brokerless socket messaging with common request/reply, routing, fan-out, or push/pull socket patterns | ZeroMQ (`REQ/REP`, `ROUTER/DEALER`, `PUB/SUB`, `PUSH/PULL`) | It can avoid Aeron's Media Driver and Channel/Stream setup when those features are not needed. Delivery recovery, persistence, and application-level semantics still need to be designed and tested for the chosen ZeroMQ socket pattern. |
| Broker-managed durable queues, acknowledgements, routing, or consumer groups | A message broker such as RabbitMQ or Kafka, selected for the required queue or retained-log semantics | Aeron Archive records and replays Aeron Streams, but it is not a general-purpose broker with managed queues and consumer groups. |
| Transactional updates spanning a trading message and database state, or an end-to-end exactly-once guarantee | A transactional messaging/database design with idempotent handlers and explicit reconciliation | Aeron provides transport and recording primitives, not distributed transactions or exactly-once business processing. |
| Service discovery, authorization policy, schema governance, leader election, or operational orchestration | The application's platform, registry, coordinator, or a higher-level service framework | These concerns are outside the C/C++ Media Driver and client APIs documented by this port. |

ZeroMQ is not universally faster or more reliable than Aeron, and it is not a
drop-in replacement for Aeron's IPC log or Archive APIs. Compare complete
workloads—including back pressure, reconnect behavior, ordering, persistence,
and deployment operations—rather than choosing from a library-only throughput
number.

## 9. Static libraries versus DLLs

On Windows, the primary Aeron library linkage follows the triplet. The standard
`x86-windows` and `x64-windows` triplets produce DLLs and import libraries.
Static triplets produce static libraries. The explicitly named `_static` CMake
targets are also installed as static alternatives.

| Triplet | Primary Aeron targets | Explicit `_static` targets | CRT and runtime deployment |
|---------|-----------------------|----------------------------|----------------------------|
| `x86-windows`, `x64-windows` | Shared DLLs (`aeron.dll`, `aeron_driver.dll`; `aeron_archive_c_client.dll` with the `archive` feature) and import `.lib` files | Static `.lib` files | `/MD`; keep Aeron DLLs from `bin` beside the application or on `PATH`; the VC++ runtime is also required |
| `x86-windows-static-md`, `x64-windows-static-md` | Static `.lib` files | Static `.lib` files | `/MD`; no Aeron DLL, but the VC++ runtime is required |
| `x86-windows-static`, `x64-windows-static` | Static `.lib` files | Static `.lib` files | `/MT`; no Aeron DLL or dynamic VC++ runtime |

```mermaid
flowchart LR
    T1["x86-windows<br/>x64-windows"] --> DLL["Aeron DLLs + import .lib<br/>dynamic CRT /MD"]
    T2["x86-windows-static-md<br/>x64-windows-static-md"] --> SMD["static Aeron .lib<br/>dynamic CRT /MD"]
    T3["x86-windows-static<br/>x64-windows-static"] --> SMT["static Aeron .lib<br/>static CRT /MT"]
    DLL --> EXE["application or aeronmd.exe"]
    SMD --> EXE
    SMT --> EXE
```

What this means for IPC and UDP trading services:

- Behavior and wire format are identical for static and dynamic triplets. The
  limits in section 8 and the address-space rules do not depend on this choice.
- DLL versus static linkage is local to each process; it does not change IPC
  shared-memory or UDP interoperability between processes. Each process still
  uses its own Aeron client and local media-driver connection.
- For dynamic triplets, deploy the Aeron DLLs from `installed/<triplet>/bin`
  with the application or ensure that directory is on `PATH`. The packaged
  `aeronmd.exe` and `aeronmd_s.exe` are large-address-aware; with a dynamic
  triplet, make their Aeron runtime DLL dependencies available as well.
- With static linking, avoid linking separate copies of Aeron into multiple
  modules in one process: each copy has separate client state. Share the
  `aeron_t` handle from the module that owns the client.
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

- `/LARGEADDRESSAWARE` is a property of the executable and applies to the
  process whether Aeron is static or loaded from DLLs. Set it on your own x86
  executable as described in section 3.
- The CMake targets `aeron::aeron` and `aeron::aeron_driver` follow the triplet
  linkage; `aeron::aeron_static` and `aeron::aeron_driver_static` are static.
  Their link interfaces include the required Windows system libraries.
- The port forces static linkage for MinGW builds.

## 10. Tested x86 and x64 interoperability

These results were measured with the packaged x86 and x64 `aeronmd.exe` and the C
client from section 5, built with this port (`x86-windows-static` and
`x64-windows-static`, Aeron 1.54.4 including the x86 shared-memory patch) on
64-bit Windows 11. Each test checked every byte on receipt (unless stated
otherwise) and sent 2000 messages of 1000 bytes. "Sub x86" means the subscriber
was a 32-bit process. After each run the counters were also read back with no
errors.

| Test | Result |
|------|--------|
| IPC, 16 MiB term: x64 pub to x86 sub, x86 pub to x64 sub, with an x64 driver and with an x86 driver | pass in all 4 combinations |
| UDP (localhost), 16 MiB term: the same 4 combinations | pass in all 4 combinations |
| IPC and UDP, minimum term 64 KiB, 500 messages of 8192 bytes (the largest message allowed for that term) | pass |
| IPC, term 32 KiB (below the minimum) | publication rejected: `(22) Invalid argument`, `term length less than min length of 65536` |
| IPC, term 100000 (not a power of two) | publication rejected: `(22) Invalid argument`, `term length not a power of 2` |
| IPC, x64 pub to x86 sub, terms 128 MiB, 256 MiB, 512 MiB | pass, with and without `/LARGEADDRESSAWARE` |
| UDP, x64 pub to x86 sub, terms 128 MiB and 512 MiB | pass, with and without `/LARGEADDRESSAWARE` |
| IPC and UDP, x64 pub to x86 sub, term 1 GiB (the maximum) | x64 publisher succeeds, x86 subscriber never receives data |
| UDP, mtu 65504 (the maximum), 200 messages of 60000 bytes, x64 to x86 and x86 to x64 | pass |
| UDP, default mtu 1408, 200 messages of 100000 bytes (fragmented, reassembled with `aeron_fragment_assembler`), both directions | pass |
| Full-content check, IPC and UDP, x64 and x86 driver, all 4 pub/sub combinations (16 combinations): 3000 messages (IPC) or 500 messages (UDP) of 60 bytes up to 2 MiB, including 1376, 1377 (the fragmentation boundary) and the 2 MiB maximum. Each message carries a sequence number, a length, `INT64_MIN`, `INT64_MAX`, -1, a 64-bit pattern, a double, pseudo-random bytes and a 64-bit FNV-1a checksum. The receiver regenerates and compares every byte and checks the sequence is gapless | pass in all 16 combinations, 0 mismatches, 0 gaps |

The full-content check proves that 64-bit integers, doubles and all payload bytes survive
a 32-bit/64-bit exchange unchanged. Note that Aeron moves bytes; the layout of your own
messages is your responsibility (see the dos and don'ts below), and the test used fixed-width types
with `memcpy`.

Not covered by these tests: several large logs mapped in one x86 process at the
same time, 4 GiB total, other operating systems, UDP with a 256 MiB term, and
subscribers that join in the middle of a stream.
## 11. What a failed x86 mapping looks like

With a 1 GiB term, the x86 subscriber is created successfully and then never
receives anything, while the x64 publisher keeps working and sees no error.
The only sign is an error printed by the x86 process:

```
AERON-ERROR (11): (8) Not enough memory resources are available to process this command.
[aeron_mmap, aeron_fileutil.c:89] MapViewOfFileEx failed
[aeron_raw_log_map_existing, aeron_fileutil.c:1395] filename: ...\images\9.logbuffer
```

The same failure on IPC names ...\publications\N.logbuffer. The new size check in the patch\n(EFBIG) only triggers when a log length exceeds SIZE_MAX, so a 1 GiB term (about 3 GiB mapped) still\nfails at MapViewOfFileEx on x86.\n\nAlways install an error handler on the x86 side, add a receive timeout, and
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
`x86-windows-static` and `x64-windows-static` builds of this port (Aeron 1.54.4), using a small C program that links
`aeron::aeron`. Every message is verified. Treat them as **relative indications, not benchmarks**: each cell is a
single run, the machine was not isolated, and there is no tuning (default MTU 1408, 16 MiB term length,
busy-spinning pollers). These numbers were re-measured with a rebuilt harness and replace earlier ones.

```mermaid
flowchart LR
    P["perf pub<br/>x86 or x64"] -- "offer / offerv / try_claim<br/>(shared or exclusive publication)" --> D(("aeronmd<br/>x64 or x86"))
    D -- "IPC: shared log<br/>UDP: localhost sockets" --> S["perf sub<br/>x86 or x64<br/>fragment assembler"]
    S -. "throughput = bytes / (last - first message time)" .- P
```

Throughput is measured on the subscriber. Each run sent about 64 MiB (IPC) or 16 MiB (UDP) of payload, with
a message count of at least 200 and at most 500,000. Latency is an echo round trip (ping to pong and back) over
two streams, 20,000 samples after a 2,000-message warm-up, in microseconds (timer resolution 0.1 us, so
values such as 0.2 us are coarse).

### 13.1 Throughput by message size

Cells are MB/s. Columns are the publisher and subscriber bitness. Messages above the MTU payload (1376 bytes)
are fragmented and reassembled.

x64 driver, IPC:

| Size | 64/64 | 64/32 | 32/64 | 32/32 |
|---|---|---|---|---|
| 32 B | 601 | 450 | 633 | 439 |
| 256 B | 2,633 | 2,157 | 2,262 | 2,059 |
| 1400 B | 2,843 | 2,312 | 2,501 | 2,841 |
| 8 KiB | 2,820 | 2,789 | 2,681 | 2,691 |
| 64 KiB | 2,641 | 2,682 | 2,513 | 2,805 |
| 1 MiB | 4,735 | 5,049 | 4,165 | 4,966 |

x64 driver, UDP (loopback):

| Size | 64/64 | 64/32 | 32/64 | 32/32 |
|---|---|---|---|---|
| 32 B | 26 | 31 | 31 | 33 |
| 256 B | 69 | 58 | 58 | 65 |
| 1400 B | 70 | 69 | 65 | 64 |
| 8 KiB | 85 | 83 | 72 | 96 |
| 64 KiB | 82 | 77 | 75 | 85 |
| 1 MiB | 80 | 94 | 88 | 85 |

x86 driver, IPC:

| Size | 64/64 | 64/32 | 32/64 | 32/32 |
|---|---|---|---|---|
| 32 B (median of 5 runs) | 611 | 456 | 645 | 357 |
| 1400 B | 2,268 | 2,303 | 2,312 | 2,155 |
| 64 KiB | 2,736 | 2,603 | 2,280 | 2,279 |

x86 driver, UDP (loopback):

| Size | 64/64 | 64/32 | 32/64 | 32/32 |
|---|---|---|---|---|
| 32 B | 33 | 47 | 38 | 42 |
| 1400 B | 52 | 47 | 53 | 45 |
| 64 KiB | 85 | 84 | 95 | 92 |

The 32-byte IPC row for the x86 driver is the median of 5 runs per combination (ranges 586 to 621, 420 to 465,
436 to 652 and 337 to 365 MB/s, which is about 11 to 20 million messages per second). The slow outliers
seen in an earlier single-run measurement did not recur. Differences of 10 to 30 percent between the
combinations are within normal run-to-run variation at this message rate.

### 13.2 Throughput by publish method

1024-byte messages, x64 driver, MB/s. `offer` copies one buffer, `offerv` gathers two buffers, `claim` is
`try_claim` (zero-copy write into the log). `+x` means an exclusive publication.

IPC:

| Method | 64/64 | 64/32 | 32/64 | 32/32 |
|---|---|---|---|---|
| offer | 2,424 | 2,505 | 2,275 | 2,499 |
| offerv | 2,637 | 2,873 | 2,261 | 2,062 |
| claim | 2,882 | 2,158 | 2,292 | 2,320 |
| offer+x | 2,377 | 2,616 | 2,463 | 2,577 |
| offerv+x | 2,723 | 2,212 | 2,299 | 2,181 |
| claim+x | 2,540 | 2,609 | 2,567 | 2,398 |

UDP (loopback):

| Method | 64/64 | 64/32 | 32/64 | 32/32 |
|---|---|---|---|---|
| offer | 58 | 62 | 64 | 99 |
| offerv | 85 | 61 | 69 | 91 |
| claim | 71 | 71 | 57 | 62 |
| offer+x | 71 | 64 | 64 | 65 |
| offerv+x | 69 | 61 | 75 | 62 |
| claim+x | 74 | 81 | 57 | 51 |

### 13.3 Round-trip latency

Microseconds, echo round trip, `offer` on a shared publication. IPC and UDP are loopback on the same host.

| Driver | Channel | Size | pub/sub | p50 | p99 | p99.9 | max |
|---|---|---|---|---|---|---|---|
| x64 | ipc | 32 B | 64/64 | 0.2 | 2.6 | 3.3 | 274.5 |
| x64 | ipc | 32 B | 64/32 | 0.2 | 2.6 | 3.3 | 268.0 |
| x64 | ipc | 32 B | 32/64 | 0.2 | 2.6 | 3.5 | 345.4 |
| x64 | ipc | 32 B | 32/32 | 0.3 | 2.6 | 4.0 | 282.8 |
| x64 | ipc | 1400 B | 64/64 | 0.5 | 7.2 | 262.8 | 344.5 |
| x64 | ipc | 1400 B | 64/32 | 0.6 | 7.3 | 264.2 | 333.6 |
| x64 | ipc | 1400 B | 32/64 | 0.6 | 6.9 | 254.5 | 310.9 |
| x64 | ipc | 1400 B | 32/32 | 0.7 | 7.3 | 263.1 | 298.3 |
| x64 | udp | 32 B | 64/64 | 28.4 | 50.2 | 4196.6 | 4914.6 |
| x64 | udp | 32 B | 64/32 | 30.2 | 42.4 | 74.4 | 4026.5 |
| x64 | udp | 32 B | 32/64 | 31.9 | 42.3 | 70.4 | 4029.9 |
| x64 | udp | 32 B | 32/32 | 34.7 | 52.7 | 3972.9 | 4209.0 |
| x64 | udp | 1400 B | 64/64 | 62.6 | 125.2 | 4070.1 | 4733.6 |
| x64 | udp | 1400 B | 64/32 | 68.4 | 148.4 | 4227.0 | 4856.8 |
| x64 | udp | 1400 B | 32/64 | 55.1 | 129.3 | 4059.2 | 4850.8 |
| x64 | udp | 1400 B | 32/32 | 65.1 | 3984.6 | 4196.3 | 4712.2 |
| x86 | ipc | 32 B | 64/64 | 0.2 | 2.6 | 3.3 | 295.0 |
| x86 | ipc | 32 B | 64/32 | 0.2 | 2.6 | 3.4 | 268.9 |
| x86 | ipc | 32 B | 32/64 | 0.2 | 2.6 | 3.4 | 268.1 |
| x86 | ipc | 32 B | 32/32 | 0.3 | 2.6 | 5.6 | 298.0 |
| x86 | ipc | 1400 B | 64/64 | 0.5 | 6.7 | 260.4 | 304.4 |
| x86 | ipc | 1400 B | 64/32 | 0.7 | 8.1 | 277.2 | 370.4 |
| x86 | ipc | 1400 B | 32/64 | 0.6 | 7.1 | 258.4 | 326.9 |
| x86 | ipc | 1400 B | 32/32 | 0.7 | 7.3 | 264.4 | 309.3 |
| x86 | udp | 32 B | 64/64 | 29.9 | 50.7 | 4008.1 | 4381.8 |
| x86 | udp | 32 B | 64/32 | 31.9 | 45.9 | 121.2 | 4179.1 |
| x86 | udp | 32 B | 32/64 | 37.4 | 47.8 | 86.0 | 4007.1 |
| x86 | udp | 32 B | 32/32 | 30.7 | 47.0 | 74.6 | 3088.1 |
| x86 | udp | 1400 B | 64/64 | 72.6 | 115.6 | 4006.5 | 4730.7 |
| x86 | udp | 1400 B | 64/32 | 68.2 | 129.2 | 4226.3 | 4806.9 |
| x86 | udp | 1400 B | 32/64 | 72.3 | 135.9 | 4151.3 | 4872.2 |
| x86 | udp | 1400 B | 32/32 | 61.0 | 135.5 | 4070.6 | 4818.8 |

### 13.4 What the measurements show

- **Bitness of the client does not change the picture.** Within the noise of single runs, IPC and UDP
  results for 64/64, 64/32, 32/64 and 32/32 are the same order of magnitude, and every combination
  delivered every message intact.
- **The driver's bitness does not matter either**, so mixed x86/x64 setups need no performance workaround.
- **IPC is far faster than UDP on the same host**: 2 to 5 GB/s versus 25 to 100 MB/s, and sub-microsecond
  versus 30 to 70 us median round-trip latency. Use IPC for same-host traffic.
- **Message size dominates throughput.** Small messages are limited by per-message cost (10 to 20 million
  per second over IPC); large messages are limited by memory bandwidth. On UDP loopback in this setup,
  bytes per second stayed roughly flat at 25 to 100 MB/s, so it is not a guide to network performance.
- **Publish method makes no measurable difference** at 1 KiB.
- **UDP tail latency has spikes of about 4 ms** at p99.9 or max in most rows, regardless of bitness. IPC
  p99 stays below 10 us; the 250 us p99.9 for 1400 B comes from the fragmented messages and the max is
  below 0.4 ms.
- **Harness note:** IPC round-trip times of a few tenths of a microsecond are busy-spin figures
  and need a dedicated core per process; with a sleeping idle strategy expect much more.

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

## 15. Complete upstream source-tree validation report

The complete validation record from the upstream Aeron source tree follows. Its results are distinct from the package-specific guidance and measurements earlier in this document.

### Windows x86/x64 C API interoperability and validation

Validation snapshot: 2026-12-30

This report records the x86 Windows work, test matrix, performance measurements, interoperability scope, and practical 32-bit limits. The C API's existing README (`aeron-client/src/main/c/README.md`) remains the short setup and support-status reference.

The application-oriented sections below follow the general shape of the [vcpkg Aeron usage guide](https://github.com/xbotuk/vcpkg/blob/10bd32f376f698123000244ecb5b33bc71ed54a8/ports/aeron/usage.md). Port-specific package details are labeled as such; its benchmark and capacity claims are not presented as results from this branch.

#### Executive summary

The Windows x86 C client and C++ wrapper were updated to safely access shared 64-bit values and to reject file mappings whose lengths cannot fit the process address space. The native C and C++ clients connected to x86 and x64 C media drivers in all tested bitness combinations over IPC and UDP.

This addresses the specific blanket claim that a 32-bit client cannot connect to a 64-bit media driver only within the tested scope: **Windows C/C++ clients and the C media driver built from this branch**. The test matrix did not run Java system tests or test a live Java MediaDriver with an x86 client. It does not establish support for every Aeron language binding, version, operating system, or feature, and it does not make Windows a production-supported C API platform.

The 32-bit address-space constraint remains real. A maximum-size term is not a promise that an x86 process can map the raw log containing it. Choose term sizes and the number of active logs for the address space actually available to each process.

Background: [aeron-io/aeron#2101](https://github.com/aeron-io/aeron/issues/2101#issuecomment-5572432840) and [PR #2341](https://github.com/aeron-io/aeron/pull/2341).

#### Changes recorded

The implementation was committed as `a6a6dd4ea2f7a04681dfef80013c46cd9a7a98ff`. The Windows interoperability and address-space section in the `C API README` was committed as `e37c16e2ee730c58b2347a69fbdeefa5bea1c621`.

##### Shared 64-bit access and layout

- Added plain shared-value access macros in `concurrent/aeron_atomic.h`. On 32-bit MSVC, `concurrent/aeron_atomic64_msvc.h` uses single-copy 64-bit load/store operations (`__iso_volatile_load64` / `__iso_volatile_store64`, or Clang's atomic builtins). Acquire/release variants retain their barriers. The load path does not write to the source mapping, which matters for read-only CnC and report mappings.
- Routed the relevant plain 64-bit operations in `concurrent/aeron_counters_manager.c`, `concurrent/aeron_counters_manager.h`, and `aeron_exclusive_publication.h` through these accessors.
- Updated the C++ wrapper's weak 64-bit accesses in `../cpp_wrapper/concurrent/AtomicBuffer.h` and `../cpp_wrapper/concurrent/AtomicCounter.h` to use the x86 access helpers.
- Added compile-time offset and size assertions for shared CnC metadata, broadcast descriptors, counter descriptors, error/loss-report entries, MPSC ring descriptors, and UDP protocol headers. These catch compiler/bitness layout drift at build time rather than allowing incompatible structures to be mapped silently.

These are shared-data accesses, not a replacement for Aeron's atomic read-modify-write operations: operations such as counter increments continue to use the existing interlocked primitives.

##### Mapping limits and error handling

- Added a mapping-length check in `util/aeron_fileutil.c` before narrowing a 64-bit file/log length to 32-bit `size_t`. An unrepresentable length is rejected with `EFBIG`; it is not truncated.
- Added x86 coverage for this rejection and skipped tests that require mapping files larger than 2 GiB when the test process has a 32-bit address space in `../../test/c/util/aeron_fileutil_test.cpp`.
- Changed `../../test/c/aeron_client_conductor_test.cpp`'s oversized synthetic mapping length from `INT64_MAX` to `SIZE_MAX`, so the test value is representable by the process under test.

The length guard only addresses representability. A length that fits `size_t` can still fail to map when the process lacks a sufficiently large contiguous virtual-address range.

##### x86 format-string fixes and deterministic tests

Fixed format/argument-width mismatches exposed by the x86 Windows build. The affected code includes allocation, socket, broadcast, log-buffer, URI, deque, driver socket/window validation, receive-channel, UDP transport, and driver-URI diagnostics. These changes keep diagnostic formatting defined when `size_t`, socket handles, or other values have different widths from the format's fixed-width integer specifier.

Initialized previously indeterminate publication-image test buffers/structures in `../../../../aeron-driver/src/test/c/aeron_publication_image_test.cpp`. This removes x86-dependent garbage from the test fixtures.

##### Complete source-file inventory for the implementation commit

The commit changed the following 28 files:

- Shared values and layout: `aeron_cnc_file_descriptor.c`, `aeron_exclusive_publication.h`, `concurrent/aeron_atomic.h`, `concurrent/aeron_atomic64_msvc.h`, `concurrent/aeron_broadcast_transmitter.c`, `concurrent/aeron_counters_manager.c`, `concurrent/aeron_counters_manager.h`, `concurrent/aeron_distinct_error_log.c`, `concurrent/aeron_mpsc_rb.c`, `concurrent/aeron_logbuffer_descriptor.c`, `protocol/aeron_udp_protocol.c`, `reports/aeron_loss_reporter.c`, `../cpp_wrapper/concurrent/AtomicBuffer.h`, and `../cpp_wrapper/concurrent/AtomicCounter.h`.
- Mapping and tests: `util/aeron_fileutil.c`, `../../test/c/util/aeron_fileutil_test.cpp`, `../../test/c/aeron_client_conductor_test.cpp`, and `../../../../aeron-driver/src/test/c/aeron_publication_image_test.cpp`.
- x86 format/diagnostic argument fixes: `aeron_alloc.c`, `aeron_socket.c`, `concurrent/aeron_broadcast_receiver.c`, `uri/aeron_uri.c`, `util/aeron_deque.c`, `../../../../aeron-driver/src/main/c/aeron_driver.c`, `../../../../aeron-driver/src/main/c/aeron_driver_conductor.c`, `../../../../aeron-driver/src/main/c/media/aeron_receive_channel_endpoint.c`, `../../../../aeron-driver/src/main/c/media/aeron_udp_channel_transport.c`, and `../../../../aeron-driver/src/main/c/uri/aeron_driver_uri.c`.

The root CMake configuration also adds `/LARGEADDRESSAWARE` to 32-bit executables when built with MSVC; see `../../../../CMakeLists.txt`.

#### 32-bit and 64-bit design constraints

##### Shared-memory rules

Processes do not share virtual addresses. An x86 client and an x64 driver can map the same file at different base addresses, so shared structures must contain fixed-width values and offsets, not pointers that one process could dereference in another process. The compile-time layout assertions protect the key CnC, counter, log, report, and protocol structures used here.

Plain 64-bit reads/writes also need architecture-aware treatment. A plain 64-bit access is single-copy atomic on the tested x64 platform, but not on 32-bit x86. The x86 helpers prevent tearing for the shared values routed through them; they do not make a multi-step read/modify/write sequence atomic.

```mermaid
flowchart LR
    subgraph X86["32-bit client process"]
        C["C or C++ client"]
        V1["Its own virtual address space"]
    end
    subgraph X64["64-bit C media-driver process"]
        D["Media driver"]
        V2["Its own virtual address space"]
    end
    subgraph DIR["One local Aeron directory"]
        CNC["CnC metadata and command buffers"]
        LOG["File-backed raw log partitions"]
        CTR["Counters and reports"]
    end
    C <-->|"map at x86-local addresses"| CNC
    D <-->|"map at x64-local addresses"| CNC
    C <-->|"map shared file-backed log"| LOG
    D <-->|"map shared file-backed log"| LOG
    C <-->|"fixed-width values / offsets"| CTR
    D <-->|"fixed-width values / offsets"| CTR
```

##### Address-space budget

Aeron raw logs contain three term partitions plus metadata. A useful planning approximation is:

`raw-log mapping ~= 3 * term length + metadata and alignment`

| Term length | Approximate one raw-log mapping |
|---:|---:|
| 16 MiB | 48 MiB |
| 64 MiB | 192 MiB |
| 1 GiB | 3 GiB |

This is the mapping for one raw log, not the total process footprint. Active publications/subscriptions, CnC, counters, DLLs, stacks, heaps, and other mappings consume additional address space. Fragmentation can prevent a contiguous mapping even when aggregate free address space appears sufficient.

- A 32-bit process has a 32-bit `size_t`; a file length greater than `SIZE_MAX` is rejected with `EFBIG`.
- On 64-bit Windows, an x86 executable marked `/LARGEADDRESSAWARE` can have up to 4 GiB of user-mode virtual address space. That is an upper bound, not a guarantee of a contiguous 3 GiB region. The x86 executables produced by this CMake configuration were verified to carry the flag. Applications embedding the C client in their own executable must set the flag on their executable too.
- On 32-bit Windows, user-mode address space is lower and depends on operating-system configuration.
- x64 processes have substantially more virtual address space, but mapping can still fail because of system resource limits or other constraints.

The current sample defaults are 64 MiB term length for IPC and 16 MiB for network channels. Defaults are not a capacity guarantee for a process with many active logs.

```mermaid
flowchart TD
    T16["16 MiB term"] --> L16["About 48 MiB raw log"]
    T64["64 MiB term"] --> L64["About 192 MiB raw log"]
    T1G["1 GiB term"] --> L1G["About 3 GiB raw log"]
    L16 --> SUM["Add every other active log and process mapping"]
    L64 --> SUM
    L1G --> SUM
    SUM --> FIT{"One sufficiently large contiguous VA range?"}
    FIT -->|"No"| FAIL["Mapping can fail, even if file length fits size_t"]
    FIT -->|"Yes"| MAP["Mapping may proceed; workload/resources still matter"]
```

##### Interoperability scope

- Tested: x86 and x64 Windows C/C++ clients with x86 and x64 **C media drivers**, over IPC and UDP, using compatible Aeron builds.
- IPC requires the clients and local driver to use the same local Aeron directory.
- For UDP, each client still communicates with its local media driver through that host's Aeron directory; the media driver transports UDP frames to the remote endpoint. A remote host has its own local directory.
- Not tested: a live x86 client with a Java MediaDriver, 32-bit Windows itself, other operating systems, or arbitrary cross-version combinations.
- Windows C API support remains for local development; the C API README identifies Linux as the production-supported platform.

#### IPC and UDP examples

The C sample defaults use stream ID `1001` and UDP endpoint `localhost:20121`; see `../../../../aeron-samples/src/main/c/samples_configuration.h`. The basic samples accept `-c` for the channel and `-p` for the Aeron directory. Their source is `basic_publisher.c` and `basic_subscriber.c`.

The C URI selection itself is:

```c
const char *ipc_channel = "aeron:ipc";
const char *udp_channel = "aeron:udp?endpoint=localhost:20121";
```

Start one native C media driver first, with the directory that the clients will use:

```powershell
$env:AERON_DIR = 'C:\aeron\shared'
& .\build-x64\binaries\aeronmd.exe
```

Use the x86 or x64 build directory for each client process. For IPC, run a subscriber and publisher in separate terminals:

```powershell
.\build-x86\binaries\basic_subscriber.exe -p C:\aeron\shared -c aeron:ipc -s 1001
.\build-x64\binaries\basic_publisher.exe -p C:\aeron\shared -c aeron:ipc -s 1001 -m 5
```

For UDP, use the same channel URI and stream ID on both clients:

```powershell
.\build-x86\binaries\basic_subscriber.exe -p C:\aeron\shared -c "aeron:udp?endpoint=localhost:20121" -s 1001
.\build-x64\binaries\basic_publisher.exe -p C:\aeron\shared -c "aeron:udp?endpoint=localhost:20121" -s 1001 -m 5
```

These examples intentionally mix x86 and x64 clients with one x64 C media driver. Swap the executable paths to try the other client/driver bitness combinations. `basic_publisher` is a functional example that sends slowly; use `streaming_publisher` and `rate_subscriber` for throughput work:

```powershell
.\build-x86\binaries\rate_subscriber.exe -p C:\aeron\shared -c aeron:ipc -s 1001
.\build-x64\binaries\streaming_publisher.exe -p C:\aeron\shared -c aeron:ipc -s 1001 -m 2000000 -L 32 -l 2s
```

The corresponding C++ sample targets include `Throughput`, `PingPong`, and `ExclusivePingPong`; see `../../../../aeron-samples/src/main/cpp/CMakeLists.txt`, `Throughput.cpp`, and `PingPong.cpp`. The CMake project has no C++ `ExclusiveThroughput` target; exclusive throughput was exercised with the C `streaming_exclusive_publisher` sample.

```mermaid
sequenceDiagram
    participant P as Publisher client
    participant D as Local C media driver
    participant L as Shared raw-log file
    participant S as Subscriber client
    P->>D: Register publication through CnC
    D-->>P: Publication ready
    P->>L: Append frames into mapped term
    D->>L: Read term and manage transport
    L-->>S: Subscriber reads mapped term (IPC)
    Note over P,S: For UDP, the driver sends frames to the receiving endpoint, and clients still use local CnC/raw-log mappings.
```

#### Build and test record

##### Environment

- Windows 11 Pro, build 26300, x64 host
- AMD Ryzen 7 PRO 5850U, 8 cores / 16 logical processors
- MSVC 14.52; CMake 4.3.4
- Gradle 9.9.4 and Azul Java 27.0.1.1 for the Archive-enabled build
- x86 tests used 32-bit executables on this x64 Windows host; a 32-bit Windows OS was not tested

##### Compiler and ABI support tested

The GCC and Clang bundles in `E:\Programs\RT\mingw32` and `E:\Programs\RT\mingw64` use GNU Windows targets. Each also provides `clang-cl`, which targets the MSVC ABI; that is a distinct frontend and toolchain mode from MinGW Clang.

| Frontend / target | CMake configure | Native build | Result |
|---|---|---|---|
| GCC 16.2.0, GNU x86 | No, by default | No | CMake stops at the `POLL` / `EPOLL` / `WSAPoll` availability check. A direct x86 compile probe including `aeron_atomic.h` also fails with `Unsupported CPU type!`; this branch has no GCC x86 atomic implementation. |
| Clang 23.1.3, GNU x86 | No, by default | No | Same `WSAPoll` configure failure and unsupported GCC-family x86 atomic implementation. |
| GCC 16.2.0, GNU x64 | No, by default | No | With the Winsock feature check and libraries supplied manually, configuration completes, but compilation fails in `aeron_clock.c` because `CLOCK_MONOTONIC_RAW` is unavailable for this Windows target. |
| Clang 23.1.3, GNU x64 | No, by default | No | With the Winsock feature check and libraries supplied manually, configuration completes, but compilation fails on the POSIX `CLOCK_MONOTONIC_RAW` path and missing `dlfcn.h`. |
| `clang-cl` 23.1.3, MSVC ABI x86 | Yes, in the x86 Visual Studio environment | No | Compilation fails in `aeron_fileutil.c` on an undeclared `aeron_delete_directory_contents`; it also reports a conflicting x86 `__builtin_popcountll` definition in `aeron_netutil.c`. |
| `clang-cl` 23.1.3, MSVC ABI x64 | Yes, in the x64 Visual Studio environment | No | Compilation fails in `aeron_fileutil.c` on an undeclared `aeron_delete_directory_contents`. |
| MSVC 14.52, x86 and x64 | Yes | Yes | The builds and test results below are the validated configurations for this report. |

For the GNU x64 checks, manually setting `WSAPOLL_PROTOTYPE_EXISTS` and the Winsock libraries bypassed a CMake detection limitation only; it did not provide a supported configuration. No GNU-target or `clang-cl` build completed, and no tests or performance runs were performed with those frontends. Therefore, the successful MSVC results must not be generalized to GCC/MinGW or Clang/clang-cl. The installed Windows GCC/Clang combinations are **not currently validated/workable for building this repository as-is**.

The x86 and x64 Release, Debug, and RelWithDebInfo configurations were built with warnings-as-errors and `BUILD_AERON_ARCHIVE_API=OFF`. The native suite passed **112/112 tests for each architecture/configuration** when excluding Java system tests and `pubSubTest`.

Before the multicast-capability preflight was added, the unfiltered Release run passed **112/113 CTest entries on both x86 and x64**. The failing entry was `pubSubTest`: eight parameterized cases using UDP multicast group `224.20.30.39` timed out waiting for an image, while the unicast UDP and IPC variants passed. An independent OS-socket probe reproduced the lack of local IPv4 multicast loopback on this host.

`PubSubTest` now probes local multicast loopback independently of Aeron and skips only the multicast variants when the OS probe cannot receive its own packet. On hosts where loopback multicast works, those variants still run normally. The follow-up used MSVC 14.52 and CMake 4.4.5. After this change, the complete Release native CTest suite passed **113/113 on both x86 and x64** (Archive and system tests disabled). The `pubSubTest` entry passed on both architectures; within each run, 24 GoogleTests passed and 8 multicast variants were skipped by the host capability probe, with one pre-existing disabled test.

##### MSVC Java system-test attempt

On 2026-12-31, Release x86 and x64 MSVC 14.52 builds were configured with unit and Java system tests enabled, using CMake 4.4.5 and Java 27. The x86 CTest run passed all 113 native tests; its Java system-test entry could not resolve its Maven dependencies because connections to `repo.maven.apache.org:443` were denied. The x64 native run also passed **113/113**, and its Java system-test entry failed at the same dependency-resolution stage. A `curl.exe` retry of a required Maven POM also failed to connect (exit code 7). The Java system tests therefore did not reach test execution; this is an environment/network blocker, not a reported test assertion failure.

On a subsequent retry, both the standard and slow Java system-test entries were attempted for x86 and x64. All four stopped during Gradle dependency resolution with the same Maven Central socket-permission failure, before any Java system-test cases ran. A repeated `curl.exe` check with four retries also failed to connect (exit code 7).

##### MSVC Java system-test rerun

A later retry used `curl.exe --ssl-revoke-best-effort`, retaining normal certificate validation while allowing the offline revocation check to proceed. Maven Central returned HTTP 200, Gradle resolved the dependencies, and the system-test cases ran:

| Test suite | x86 | x64 |
|---|---:|---:|
| Standard Java system tests | 900 completed, 62 failed, 80 skipped | 900 completed, 58 failed, 80 skipped |
| Slow Java system tests | 243 completed, 6 failed, 29 skipped | 243 completed, 6 failed, 29 skipped |

The failures show host networking restrictions rather than one consistent Aeron assertion failure: test output includes Winsock `10013` (socket access denied) for loopback binds and timeouts on multicast group `224.20.30.39`. Two standard-suite cases also failed while setting `IP_TOS` (`WSAEINVAL`, 10022). The slow-suite failures included flow-control waits ending in an unexpected interrupt. These suites are not passing on this host; the results should not be treated as clean Java/C-driver interoperability validation.

Follow-up: the Windows C driver now treats `IP_TOS`/`IPV6_TCLASS` as best effort (Windows rejects the value without a QoS policy), which fixed the two `IP_TOS` cases. A full x64 standard-suite rerun then had 56 failures: 2 are Winsock 10013 because `svchost` (a Windows service) owns UDP port 5050 on this host, and the rest are multicast-group (`224.20.30.39`) cases that cannot loop back on this host.

##### Archive API

The Archive-enabled Release configuration was also built for x86 and x64 with `BUILD_AERON_ARCHIVE_API=ON`. Gradle generated the `aeron-all` jar, and both native builds compiled the C Archive client and its C/C++ test targets.

Archive-specific CTest result:

| Architecture | Passed | Failed |
|---|---:|---:|
| x86 | 11 | 0 |
| x64 | 11 | 0 |

The 11 tests were `aeron_archive_async_connect_leak_test`, `aeron_archive_persistent_subscription_context_test`, `aeron_archive_recording_pos_test`, `aeron_archive_async_client_test`, `aeron_archive_persistent_subscription_test`, `aeron_archive_persistent_subscription_resilience_test`, `aeron_archive_test`, `persistentSubscriptionContextTestW`, `archiveContextTestW`, `archiveTestW`, and `persistentSubscriptionTestW`.

Gradle's first download attempt encountered an offline Schannel certificate-revocation check. The retry used `curl --ssl-revoke-best-effort` while retaining certificate validation, then matched the downloaded Gradle archive against the published SHA-256 (`69da9326e9172e435e986b750a438985ebd0b5ba2b908150f4e04b3be18f15d1`). The wrapper then ran successfully. The first native build attempt was launched outside the Visual Studio toolchain environment and could not locate `ws2_32.lib`; rerunning inside the matching `vcvarsall.bat x86` / `vcvarsall.bat x64` environment built successfully.

##### Reproducing the configurations

Run each configure/build command in the matching Visual Studio developer environment. Configure x86 with `vcvarsall.bat x86`; configure x64 with `vcvarsall.bat x64`.

```powershell
cmake -S . -B build-x86 -G Ninja -DCMAKE_BUILD_TYPE=Release -DAERON_BUILD_SAMPLES=ON -DBUILD_AERON_ARCHIVE_API=OFF
cmake --build build-x86 --config Release --parallel 8
ctest --test-dir build-x86 --output-on-failure -E "java_system_tests|pubSubTest"
```

Repeat with `build-x64` from the x64 developer environment. To enable the C Archive API and its tests, add `-DBUILD_AERON_ARCHIVE_API=ON`; this invokes the Gradle wrapper and requires its configured Gradle distribution and Java toolchain.

The Archive-only test selection used for this report was:

```powershell
ctest --test-dir build-x86 -R "(archive|Archive|persistentSubscription)" --output-on-failure --timeout 300
ctest --test-dir build-x64 -R "(archive|Archive|persistentSubscription)" --output-on-failure --timeout 300
```

#### Performance results

All performance samples were Release builds. The matrix covered the four C client / C media-driver bitness pairs (`x86/x86`, `x86/x64`, `x64/x86`, `x64/x64`) over IPC and UDP.

| Sample / mode | Transport | Payload | Result across tested bitness pairs |
|---|---|---:|---:|
| C regular throughput | IPC | 32 B | 16.21-29.69 million messages/s |
| C exclusive throughput | IPC | 32 B | 33.54-36.36 million messages/s |
| C regular throughput | IPC | 1 KiB | 3.766-4.111 million messages/s |
| C regular throughput | UDP | 32 B | 612,600-641,500 messages/s |
| C exclusive throughput | UDP | 32 B | 621,400-645,400 messages/s |
| C regular throughput | UDP | 1 KiB | 36,770-42,090 messages/s |
| C++ regular throughput | IPC | 32 B | 1.996-1.998 million messages/s |
| C++ regular throughput | IPC | 1 KiB | 499,100-499,400 messages/s |
| C++ regular throughput | UDP | 32 B | 563,100-750,900 messages/s |
| C++ regular throughput | UDP | 1 KiB | 28,420-69,240 messages/s |

All 16 C++ throughput runs received the exact requested totals: 2,000,000 messages for 32-byte payloads and 500,000 for 1 KiB payloads.

Latency measurements used 10,000 measured messages per run:

| Sample / mode | Transport | Mean latency across cases | Maximum observed latency range |
|---|---|---:|---:|
| C ping-pong | IPC | 0.15-0.23 us | 5.60-31.71 us |
| C ping-pong | UDP | 22.50-28.33 us | 4.00-4.66 ms |
| C++ regular ping-pong | IPC | 0.21-0.32 us | 7.40-21.21 us |
| C++ exclusive ping-pong | IPC | 0.20-0.26 us | 4.60-10.21 us |
| C++ regular ping-pong | UDP | 20.94-55.87 us | 4.22-5.67 ms |
| C++ exclusive ping-pong | UDP | 28.21-48.42 us | 4.19-4.71 ms |

The measured matrix contained 24 C throughput runs, 16 C ping-pong runs, 16 C++ throughput runs, and 16 C++ ping-pong runs. The C ping-pong matrix used all eight x86/x64 combinations of driver, pinger, and ponger bitness over both transports. The throughput matrices used the four x86/x64 client/driver pairs. These are one-pass, single-machine observations with no before/after baseline or repeated-run statistical analysis. They are not portable performance guarantees; the millisecond UDP maxima are observed tail outliers, not the mean latency.

#### Validation boundaries and operational notes

- The performance measurements exercised small messages (32 B and 1 KiB); they do not demonstrate that x86 can sustain a 1 GiB term length.
- A focused embedded IPC publish/subscribe test transferred a message with a 128 MiB term on both x86 and x64.
- Separate x86 publisher and subscriber processes connected to an x64 C media driver at both 256 MiB and 512 MiB term lengths. Each publisher completed a 10,000-message run and the subscriber received messages. The raw-log files were 805,310,464 bytes and 1,610,616,832 bytes, respectively (approximately 768 MiB and 1.5 GiB). This validates one IPC stream at the tested sizes; it does not establish maximum-term support, large-term UDP, or capacity with multiple concurrent logs.
- Large-file mapping tests requiring more than 2 GiB of address space run only in a 64-bit process. The x86-specific test checks that an unrepresentable raw-log length fails cleanly with `EFBIG`.
- Native x86/x64 C media-driver interoperability was exercised; Java system tests and live Java MediaDriver cross-bitness interoperability were not.
- The same-version and shared-directory requirements still apply. Do not mix arbitrary Aeron versions and assume their CnC layouts are compatible.
- Windows C API builds remain for local development. See the `C API README` for the project's support statement.

#### CMake and vcpkg consumption

Build the application for the same architecture as the library it links. x86 and x64 are separate build products; a 32-bit executable cannot link an x64 `.lib`, or vice versa. This restriction does not prevent separate x86 and x64 Aeron processes from communicating through compatible Aeron shared files or the UDP protocol.

The linked vcpkg port guide demonstrates these Windows triplets:

```powershell
vcpkg install aeron:x86-windows-static
vcpkg install aeron:x64-windows-static
```

Configure each application build with its matching architecture and triplet. Use separate build directories:

```powershell
cmake -S . -B build-x86 -A Win32 `
  -DCMAKE_TOOLCHAIN_FILE="$env:VCPKG_ROOT/scripts/buildsystems/vcpkg.cmake" `
  -DVCPKG_TARGET_TRIPLET=x86-windows-static

cmake -S . -B build-x64 -A x64 `
  -DCMAKE_TOOLCHAIN_FILE="$env:VCPKG_ROOT/scripts/buildsystems/vcpkg.cmake" `
  -DVCPKG_TARGET_TRIPLET=x64-windows-static
```

For a C application, the package's CMake config exposes the `aeron::aeron` target; the C++ wrapper target is `aeron::aeron_client_wrapper`:

```cmake
find_package(aeron CONFIG REQUIRED)

add_executable(publisher main.c)
target_link_libraries(publisher PRIVATE aeron::aeron)
```

```cmake
find_package(aeron CONFIG REQUIRED)

add_executable(cpp_publisher main.cpp)
target_link_libraries(cpp_publisher PRIVATE
    aeron::aeron
    aeron::aeron_client_wrapper)
```

The source-tree CMake project defines triplet-selected and explicitly static
targets, including `aeron::aeron_static`; see the root `CMakeLists.txt`. This
port builds its primary Aeron targets as DLLs for `x86-windows` and
`x64-windows`, and as static libraries for `-static` triplets. The
`aeron::aeron_static` and `aeron::aeron_driver_static` targets remain static
alternatives. Keep the application and libraries on compatible architectures
and CRT settings, and ensure dynamic builds can find their DLLs at runtime.

If producing an x86 MSVC application that needs the expanded 4-GiB user-mode virtual-address range available to 32-bit processes on 64-bit Windows, link it large-address-aware:

```cmake
if(MSVC AND CMAKE_SIZEOF_VOID_P EQUAL 4)
    target_link_options(publisher PRIVATE /LARGEADDRESSAWARE)
endif()
```

That flag does not increase the address space on 32-bit Windows, guarantee a large contiguous allocation, or make a 3-GiB mapping practical. It only permits Windows to use the larger x86 user-mode address space where the OS supports it.

```mermaid
flowchart LR
    SRC["Application source"] --> X86["Win32 + x86 triplet"]
    SRC --> X64["x64 + x64 triplet"]
    X86 --> APP32["32-bit executable and libraries"]
    X64 --> APP64["64-bit executable and libraries"]
    APP32 <-->|"Aeron IPC or UDP; separate processes"| APP64
```

#### C API publisher and subscriber patterns

These are API-focused patterns, not a replacement for the complete samples' argument parsing, timeout policy, and shutdown paths. The repository's `C publisher` and `C subscriber` are the runnable references. Their defaults use stream ID `1001` and UDP endpoint `localhost:20121`.

Install an error handler before starting the client. When the client and driver must use a non-default directory, configure it explicitly (for example, with `AERON_DIR`) so they refer to the same Aeron directory:

```c
#include <stdio.h>
#include <stdlib.h>
#include "aeronc.h"

static void on_aeron_error(void *clientd, int errcode, const char *message)
{
    (void)clientd;
    fprintf(stderr, "Aeron error %d: %s\n", errcode, message);
}

/* Configure before aeron_init/aeron_start. */
aeron_context_t *context = NULL;
aeron_t *client = NULL;
const char *aeron_dir = getenv("AERON_DIR");

if (aeron_context_init(&context) < 0 ||
    (NULL != aeron_dir && aeron_context_set_dir(context, aeron_dir) < 0) ||
    aeron_context_set_error_handler(context, on_aeron_error, NULL) < 0 ||
    aeron_init(&client, context) < 0 ||
    aeron_start(client) < 0)
{
    fprintf(stderr, "Could not initialize Aeron: %s\n", aeron_errmsg());
    /* Close any successfully-created objects on this failure path. */
}
```

The publisher registers asynchronously, then offers bytes into a publication. The same API works for an IPC channel or UDP channel:

```c
const char *channel = "aeron:udp?endpoint=localhost:20121|term-length=16m";
const int32_t stream_id = 1001;
aeron_async_add_publication_t *async = NULL;
aeron_publication_t *publication = NULL;

if (aeron_async_add_publication(&async, client, channel, stream_id) < 0)
{
    /* Report aeron_errmsg(); clean up. */
}

while (NULL == publication)
{
    if (aeron_async_add_publication_poll(&publication, async) < 0)
    {
        /* Report aeron_errmsg(); clean up. */
    }
}

const uint8_t message[] = "hello from an Aeron C publisher";
const int64_t position = aeron_publication_offer(
    publication, message, sizeof(message) - 1, NULL, NULL);

if (position < 0)
{
    /* AERON_PUBLICATION_NOT_CONNECTED, AERON_PUBLICATION_BACK_PRESSURED,
       and AERON_PUBLICATION_ADMIN_ACTION are transient states;
       retry them according to the application's deadline and backoff policy.
       Treat other negative results as a close or an error. */
}
```

For a subscriber, register the channel and stream, then poll for fragments. The fragment callback receives a pointer valid for the duration of that callback; copy data that must outlive it. Use a fragment assembler when the application consumes complete messages that can span multiple fragments:

```c
static void on_fragment(
    void *clientd,
    const uint8_t *buffer,
    size_t length,
    aeron_header_t *header)
{
    (void)clientd;
    (void)header;
    fwrite(buffer, 1, length, stdout);
    fputc('\n', stdout);
}

/* After subscription registration completes: */
const int fragments_read = aeron_subscription_poll(
    subscription, on_fragment, NULL, 10);
```

The short fragments above deliberately omit the async subscription-registration boilerplate; consult `basic_subscriber.c` for the complete registration and close sequence. Close publications/subscriptions and the client on every exit path. Do not interpret an offer retry state as proof that a subscriber has failed; use a bounded application deadline and report when it expires.

#### C++ wrapper patterns

The C++ wrapper is a native wrapper over the C client API. It uses the same channel URIs, stream IDs, driver directory, and cross-bitness rules. See the repository's `C++ publisher` and `C++ subscriber` for complete samples.

The following shows the core publication path using the wrapper's `Aeron`, `Publication`, and `AtomicBuffer` types:

```cpp
#include <array>
#include <cstdint>
#include <string>
#include <thread>
#include "Aeron.h"
#include "concurrent/AtomicBuffer.h"

const std::string channel = "aeron:ipc?term-length=16m";
const std::int32_t streamId = 1001;

aeron::Context context;
auto client = aeron::Aeron::connect(context);
const auto registrationId = client->addPublication(channel, streamId);
auto publication = client->findPublication(registrationId);

while (!publication)
{
    std::this_thread::yield();
    publication = client->findPublication(registrationId);
}

std::array<std::uint8_t, 16> bytes{};
aeron::concurrent::AtomicBuffer buffer(bytes.data(), bytes.size());
const auto position = publication->offer(
    buffer, 0, static_cast<aeron::util::index_t>(bytes.size()));

if (position < 0)
{
    // Handle transient offer states with a bounded retry policy.
}
```

For the receive side, register a subscription using `addSubscription` and `findSubscription`, then call `poll` with a fragment handler and a bounded fragment limit. Use the wrapper's `FragmentAssembler` when the handler must receive reassembled messages rather than individual fragments. As with C, the exact handler buffer lifetime is limited; copy data that must be retained. Do not share an `Aeron` C++ object between processes: each process creates its own client.

#### Stream sizing and configuration

Term length is a per-log capacity choice, not a count of total application payload bytes. The local C source enforces power-of-two term lengths from 64 KiB through 1 GiB. Defaults in this branch's C driver are 16 MiB for network terms and 64 MiB for IPC terms. A stream URI can request a particular term length, for example:

```text
aeron:ipc?term-length=16m
aeron:udp?endpoint=localhost:20121|term-length=16m|mtu=1408
```

| Setting | Source-level value or constraint | Practical interpretation |
|---|---:|---|
| Term length | 64 KiB to 1 GiB, power of two (`limits`) | Larger terms require larger raw-log mappings in every process that maps that log. |
| Network term default | 16 MiB (`C driver defaults`) | Default for the C driver's network terms in this source tree. |
| IPC term default | 64 MiB (`C driver defaults`) | Default for the C driver's IPC terms in this source tree. |
| Raw log for term `T` | Approximately `3 × T` plus metadata/alignment | A 16 MiB term is about 48 MiB per raw log; a 64 MiB term is about 192 MiB; a 1 GiB term is about 3 GiB. |
| MTU | Default 1408 bytes; maximum UDP payload is 65504 bytes (`protocol bound`) | The maximum is a protocol/source limit, not a recommendation for every network path. |
| Maximum message length | `min(term length / 8, 16 MiB)` (`calculation`) | Larger logical messages need a larger term up to the cap; UDP messages may be fragmented and reassembled. |

These are source defaults and format bounds, not a promise that an x86 process can map the maximum. For each x86 process, estimate the sum of active raw-log mappings plus CnC, counters, reports, DLLs, stacks, heaps, and other address-space users. Leave room for fragmentation and concurrent allocations. Begin mixed-bitness validation with a modest term such as 16 MiB (about 48 MiB of raw log per stream), then increase only after testing the actual number of concurrent streams and workload.

The linked vcpkg guide recommends term lengths of 128 MiB or less for its package scenario. Treat that as the guide's external recommendation, not a measured capacity limit for this branch. The measurements in this report used small payloads and did not stress maximum term length or x86 mapping capacity.

```mermaid
flowchart TD
    T["Choose term length T"] --> R["Estimate each raw log: about 3 × T + metadata"]
    R --> N["Multiply by active logs mapped by each x86 process"]
    N --> H["Add CnC, reports, counters, stacks, heaps, DLLs, and headroom"]
    H --> Q{"Can the x86 process map all files with contiguous VA?"}
    Q -->|"No or uncertain"| S["Reduce T or concurrent logs; retest"]
    Q -->|"Yes in the target workload"| V["Stress-test startup, rotation, reconnect, and sustained traffic"]
    S --> T
```

#### Mapping failures and diagnostics

The x86 length guard and an operating-system mapping failure are different cases:

- `EFBIG` means the file/log length cannot be represented by the process's `size_t`; the code rejects it rather than narrowing or truncating the length.
- A mapping API failure can still occur for a length that fits `size_t`. The likely constraint is insufficient contiguous virtual address space, but the OS error should be retained because other mapping failures are possible.

For diagnosis, record the process bitness (`sizeof(void *) * 8`), Aeron version, driver bitness, channel URI, term length, number of active streams, and the original Aeron/Windows error. Set the error callback on each client before starting it. If mapping or subscription setup fails, surface the error and stop waiting after an application-defined deadline; do not convert the failure into a successful-looking idle subscriber.

When a stream cannot be mapped in an x86 client, reduce one variable at a time: lower the stream term, reduce concurrent logs, and retry the exact failing startup/reconnect path. If it then succeeds, record the smallest stable configuration with the tested number of streams. This is a workload-specific capacity result, not a universal x86 maximum.

#### Mixed-bitness checklist

- Build every executable and library for the same architecture; use separate Win32 and x64 build directories and package triplets.
- Keep Aeron versions and CnC formats compatible. Point intended IPC peers at the same Aeron directory; use distinct directories for independent drivers.
- Prefer an x64 media driver when deployment permits, but still size every x86 client's mappings for its own virtual address space.
- Ensure every x86 process that maps a stream can accommodate that stream's raw log and its other mappings. Include active concurrent streams and reconnect/startup peaks in the budget.
- Use `/LARGEADDRESSAWARE` for your own x86 MSVC applications when they run on 64-bit Windows; it does not help a 32-bit OS and does not guarantee contiguous memory.
- Keep shared structures pointer-free and fixed-width. Use Aeron's atomic APIs for atomic operations; a plain 64-bit access helper is not a read/modify/write primitive.
- For UDP, validate the actual endpoint, firewall, route, and MTU. For IPC, validate the directory and local file-mapping behavior.
- Install an error handler, bound connection and retry waits, close resources on failure, and log the selected architecture and term settings.
- Test the exact client/driver bitness pair, transport, term size, stream count, and application payloads. Treat this report's C/C++ plus C-driver matrix as evidence only for that scope.
- Do not infer Java MediaDriver cross-bitness, 32-bit Windows capacity, or production Windows support from these native tests.
