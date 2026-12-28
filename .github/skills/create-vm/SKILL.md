---
name: create-vm
description: >-
  Create an isolated Hyper-V Windows Server VM for running untrusted code,
  such as Copilot CLI in allow-all mode reviewing and testing vcpkg pull
  requests.
disable-model-invocation: true
---

## Goal

Create a Windows Server 2025 VM with the vcpkg CI toolchain and the vcpkg repository in `C:\vcpkg`, where the user runs Copilot CLI in allow-all mode, for example `review-vcpkg-prs-today`.

## Security model

Untrusted PR code runs in the VM with Copilot's rights and can read everything in it, including the tokens. The VM gets only optional, low-power fine-grained tokens, which the user enters in the VM with `C:\vcpkg\scripts\vm\Set-Tokens.ps1`:

| Token | Settings | Used by |
|---|---|---|
| gh | Read-only: no permissions | gh, to read pull requests |
| Copilot | Resource owner the user's account, "Copilot requests" | Copilot CLI, through the `COPILOT_GITHUB_TOKEN` user variable |
| Fork | Resource owner the user's account, only the user's vcpkg fork, "Contents: Read and write" | git pushes over HTTPS, through Git Credential Manager; see `fix-reviewed-vcpkg-pr` |

## How to run

Run the whole procedure in one go. Before each step, tell the user in one sentence what happens now. Do not ask for permission to continue; stop only where the user must act or on a failure.

Scripts are in `scripts/` next to this file; `<scripts>` below is the absolute path of that folder. You run them on the host; `Initialize-VcpkgVm.ps1` sends `VcpkgVm.Guest.ps1` into the VM.

Run each elevated host script in async mode with:

```powershell
Set-ExecutionPolicy -Scope Process Bypass -Force; & '<scripts>\Start-Elevated.ps1' -Script <script file name> -Parameters @{ <name> = <value>; ... }
```

Write string values in single quotes and double any `'` in them. `Start-Elevated.ps1` shows a UAC prompt and runs the script in a new elevated window. Before each run, tell the user to approve the UAC prompt and to type any requested password in that window. Secrets never go into the chat or a command line. Then end your turn; you are notified when the window closes. `Start-Elevated.ps1` then prints the output of the run and exits with the script's exit code; a non-zero code is a failure. To report progress while it runs, read `%TEMP%\create-vm.log`.

## Procedure

1. **Check the host.** Run `powershell.exe -NoProfile -ExecutionPolicy Bypass -File '<scripts>\Test-VcpkgVmHost.ps1'`.
2. **Enable Hyper-V** if step 1 shows it not enabled: run `Enable-HyperV.ps1`. The user restarts the host, then starts the skill again.
3. **Ask everything at once.** Show the host report from step 1, then ask all questions in one form, with short field descriptions. Do not look for ISO files on the user's machine.
   - vCPU and memory: prefill the suggested values from step 1; the user decides the final values. The memory must be free on the host each time the VM starts.
   - VM name: default `vcpkg`; 1 to 15 letters, digits, or hyphens, not only digits.
   - Disk size: prefill the suggestion from step 1 for the drive of the default VHDX folder. The VHDX is dynamic and grows only as data is written.
   - VHDX folder: default the Hyper-V default folder.
   - Download the Windows Server 2025 evaluation ISO (8 GB) from https://www.microsoft.com/en-us/evalcenter/download-windows-server-2025: default yes.
   - ISO path: where to save the download, or the path of an ISO the user has. Default `%USERPROFILE%\Downloads\WindowsServer2025-Eval-x64-en-US.iso`.
4. **Create the VM.** If the user chose the download, run in async mode and wait for it to finish; if it fails, run it again, and it continues:

   ```powershell
   curl.exe -fL -C - --retry 5 -o '<ISO path>' 'https://go.microsoft.com/fwlink/?linkid=2345730'
   ```

   Run `New-VcpkgVm.ps1` with `Name`, `IsoPath`, `ProcessorCount`, `MemoryGB`, `DiskGB`, and `VhdFolder` if the user chose a folder. The user sets the password of the VM's Administrator account in the window. Tell them to save it, for example in a password manager: they need it to sign in to the VM and for step 5. Tell the user that the ISO and the new VHDX partitions appear as drives on the host for a while and not to open them. If the script fails while it waits for the first boot, the VM stays; ask the user to look at it in Hyper-V Manager.
5. **Set up the guest.** Run `Initialize-VcpkgVm.ps1` with `Name`. Add `RepoUrl` and `Branch` only if the user asks for another repository or branch than microsoft/vcpkg master. The user enters the VM password. It removes Defender, enables Remote Desktop, installs the vcpkg CI toolchain, clones the repository to `C:\vcpkg`, installs gh and VS Code Insiders, takes the `clean-baseline` checkpoint, and creates `<name>.rdp` on the user's desktop. On failure, if the output is not enough, ask the user to open `%TEMP%\vcpkg-vm\<Step>.log` in the VM.
6. **Hand over.** Give the user the next section with `<name>` filled in and the links as clickable Markdown links. Do not open the links. Then open the Remote Desktop connection without elevation: `Start-Process mstsc.exe -ArgumentList '"<path>"'`, where `<path>` is the `.rdp` path that `Initialize-VcpkgVm.ps1` printed.

## Using the VM

The VM uses "Default Switch", which is NAT through the host: code in the VM can reach the host and every network the host reaches.

1. On the host, create the tokens you need. Each one is optional: open its link and click "Generate token".
   - [gh token](https://github.com/settings/personal-access-tokens/new?name=vcpkg-vm-gh)
   - [Copilot token](https://github.com/settings/personal-access-tokens/new?name=vcpkg-vm-copilot&user_copilot_requests=read)
   - Fork token: only when `fix-reviewed-vcpkg-pr` asks for push access; it explains the settings.
2. Connect to the VM with `<name>.rdp` on your desktop. In the security warning, select Clipboard, which you need to paste tokens, and Connect. Sign in with the VM's Administrator password and accept the VM's certificate. Alternatively, open the VM in Hyper-V Manager.
3. Run `C:\vcpkg\scripts\vm\Set-Tokens.ps1` and paste each token you created. Leave a prompt empty and press Enter to skip that token.
4. Update vcpkg and start Copilot CLI:

   ```powershell
   cd C:\vcpkg
   git pull --ff-only
   .\bootstrap-vcpkg.bat -disableMetrics
   copilot --yolo
   ```

   The first `copilot` run asks to install Copilot CLI; answer `y`. If it asks you to `/login`, add the Copilot token with `Set-Tokens.ps1` instead: a token you create yourself with only "Copilot requests" is safer.
5. To review pull requests: `/review-vcpkg-prs-today investigation-root C:\vcpkg-prs`. To open the repository in VS Code Insiders: `code-insiders C:\vcpkg`.

`clean-baseline` is a checkpoint of the VM right after setup, before any tokens. To discard everything that PR code changed, revert the VM to it in vmconnect (Action > Revert) or in Hyper-V Manager. Then run `Set-Tokens.ps1` again.

To replace an expired token, regenerate it on the host at https://github.com/settings/personal-access-tokens. Then run `Set-Tokens.ps1` again and skip the other tokens.

### Optional: Linux and Android builds with WSL containers

The VM has nested virtualization, so it can run WSL containers (`wslc`) with the vcpkg CI images.

1. In the VM, run `C:\vcpkg\scripts\vm\Install-Wslc.ps1`, then restart the VM.
2. Run `C:\vcpkg\scripts\vm\New-WslcImages.ps1` to build the images from the Dockerfiles in `C:\vcpkg\scripts\azure-pipelines`, with the CI image names. Add `-Image linux` to build only the x64 Linux image.

`Install-Wslc.ps1` also creates `%LOCALAPPDATA%\wslc\settings.yaml`, unless it exists, to work around [a Hyper-V bug](https://github.com/microsoft/WSL/issues/42254) that can hang every `wslc` command when the WSL container VM shuts down. The settings keep that VM running while idle, so it holds its memory until the VM restarts. Avoid `wslc system session terminate`, which can still trigger the hang. If `wslc` hangs this way, restart the VM.
