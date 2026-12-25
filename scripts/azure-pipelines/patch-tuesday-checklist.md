## First time machine setup:
* On your Dev machine:
      * [ ] For optional container testing, install [WSL with `wslc`](https://github.com/microsoft/WSL/releases) on the dev host. `wslc` runs WSL containers.
      * [ ] A blank local Windows Server 2025 VM for provisioning tests and reviews
            * [ ] Big ~2T disk
            * [ ] (Optional) Uninstall Windows Defender
            * [ ] With the VM off, enable nested virtualization on the Hyper-V host: `Set-VMProcessor -VMName "<VM name>" -ExposeVirtualizationExtensions $true`
            * [ ] Enable the WSL optional features without installing WSL yet (leave WSL itself uninstalled until after provisioning): run `Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Windows-Subsystem-Linux,VirtualMachinePlatform` in PowerShell as Administrator, then restart the VM before taking the checkpoint.
            * [ ] On Billy's machine he had to do `Disable-NetAdapterLso -Name 'Ethernet'` but this may be a hardware issue on his machine
            * [ ] (Optional) Disable "Display Shutdown Event Tracker"
            * [ ] (Optional) Disable the mode that locks down the browser
            * [ ] (Optional) Change screen resolution to something reasonable
            * [ ] A checkpoint made with this blank state
      * [ ] Have a small .vhdx "vcpkg-setup.vhdx" formatted NTFS
      * [ ] (Optional) A large ~2T .vhdx "vcpkg-work.vhdx", formatted ReFS
* On your SAW:
      * [ ] Git, PowerShell selected in the "Software Center" tool.
      * [ ] Install Azure PowerShell using the current SAW procedure. At the time of writing: `Save-Module -Name Az -Path "$env:USERPROFILE\SAWPSModulePath" -Force`

## Each Patch Tuesday:
* [ ] (Optional) Checkpoint the local Windows Server VM so you can revert if needed.
      * If you are using a vcpkg-work disk, you may wish to detach it first to exclude it from checkpointing
* [ ] Restore the local VM to its blank checkpoint and run Windows Update.
* [ ] Shut down the local VM and take a new blank checkpoint, e.g. `Blank 2026-12-15`.
* [ ] Check for depends:vm-update PRs and make relevant changes if possible.
* [ ] Check for Service 360 alerts (possibly at https://aka.ms/s360 ?) against the service named
      "C++ VCPKG Validation" for anything that requires changes.
* [ ] Mount `vcpkg-setup.vhdx` on the dev host.
* [ ] Update the tool manifest and CI deployment scripts. Keep any installers that need to be uploaded to the imaging storage account. Example prompt:
    > Update the tools in @scripts/vcpkg-tools.json and the deployment scripts in @scripts/azure-pipelines, excluding @scripts/azure-pipelines/osx. See #55001 for an example. For any materially changed Linux, ARM64 Linux, or Android container, bump its date tag in `update-containers.yml` (keeping `oras attach` tags aligned with the build/push tags) and in the corresponding consumer pipeline (`azure-pipelines.yml` or `android/azure-pipelines.yml`). Stage the installers that need uploading in a local `for-upload` directory outside the repo. Copy the Windows deployment scripts and the staged installers to the mounted setup disk so `provision-entire-image.ps1` can provision the local VM using local copies. Include a table of what changed.
* [ ] (Optional) Sanity-test changed containers on the dev host with `wslc`.
* [ ] Use the Azure portal to upload the staged installers to https://vcpkgimageminting.blob.core.windows.net/assets.
* [ ] Commit the updates and push them to a temporary branch in `microsoft/vcpkg`, not just to your fork.
* [ ] If any container tags changed, run [Update Containers](https://dev.azure.com/vcpkg/public/_build?definitionId=39) on the temporary branch and wait for it to succeed. Otherwise, skip this run.
* [ ] Unmount the setup disk from the dev host and attach it to the local VM. Boot the VM, bring the disk online in Disk Management, and note the drive letter assigned in the guest.
* [ ] In an elevated PowerShell session in the local VM, change to the directory containing `provision-entire-image.ps1` on the setup disk. Run `.\provision-entire-image.ps1` and verify that provisioning succeeded.
* [ ] Shut down the local VM, detach the setup disk, and checkpoint the provisioned VM. Include the date and provisioning commit SHA in the checkpoint name.
* [ ] From SAW: PIM elevate your SC-ALT account to get control over our Azure subscription
* [ ] From SAW: Run `Connect-AzAccount -Subscription CPP_GITHUB`, login with SC-ALT account
* [ ] From SAW: Check out the temporary branch from `microsoft/vcpkg`.
* [ ] From SAW: Run [create-image.ps1](windows/create-image.ps1) to mint the Azure CI image. This provisions a separate Azure VM; it does not capture the local VM.
* [ ] Set `ImageVersionOverride` in the [Windows pipeline](windows/azure-pipelines.yml) to the version printed as `Generated Image`. Commit the change and push the updated branch to `microsoft/vcpkg`.
* [ ] Push the same commit to your personal fork and open the PR from there.
* [ ] Run the [full rebuild](https://dev.azure.com/vcpkg/public/_build?definitionId=29) on the temporary `microsoft/vcpkg` branch at the PR head commit. Confirm that the Windows jobs use the new image version and review the rebuild results before merging. Delete the temporary branch after the PR merges.
* [ ] For local reviews, boot the provisioned local VM, run `wsl.exe --install --prerelease` in PowerShell as Administrator, and restart the VM.
* [ ] Set up your review tools in the local VM as needed, such as VS Code, Git config, and GitHub CLI.
* [ ] Shut down and checkpoint the local VM again. If you have a `vcpkg-work` disk, attach it after taking the checkpoint.
* [ ] After the PR merges, use the Azure portal to clear **Exclude from latest** on the validated image version so it becomes the gallery's latest image (while **Exclude from latest** is set, the Windows pipeline still selects it explicitly through `ImageVersionOverride`).
* If updating macOS this month (separate from the PR above):
  * [ ] Mint a new macOS base box following the [macOS imaging instructions](osx/README.md).
  * [ ] Deploy the new base box to all macOS hosts.
