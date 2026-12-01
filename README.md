# STRATA + Qwen3.8-Flash-Next IQ3_S on 64 GB Ubuntu Mini PCs

An English deployment runbook and Bash helper for AMD Ryzen AI Max / Strix Halo mini PCs with **64 GB of unified memory**, including Ryzen AI Max+ 388 configurations.

**Status: experimental. This helper has not yet been validated end to end on the target 64 GB hardware.** No generation speed or firmware compatibility is guaranteed. Inspect the STRATA launch plan on your own host before downloading the model.

## Defaults

| Setting | Value |
| --- | --- |
| Model | STRATA catalog: `qwen` / `IQ3_S` |
| Context | 32K tokens |
| Concurrent requests | 1 |
| Vision | Off |
| API | `127.0.0.1:8080` |
| Model directory | `~/Strata-data` |
| Hugging Face endpoint | `https://huggingface.co` |

The upstream installer comes from STRATA GitHub Releases. The installed STRATA catalog resolves the model repository, revision, and engine; this helper does **not pin** them. Check the printed plan for the resolved pack. An IQ3_S file from another publisher is not automatically compatible. This repository distributes no model weights or STRATA binaries.

## Requirements

- Bare-metal x86-64 Ubuntu with AMD Ryzen AI Max / Strix Halo. The helper checks PCI ID `1002:1586`; the expected engine is `linux-x86_64-hip-halo` for `gfx1151`.
- 64 GB physical RAM, checked through SMBIOS (`dmidecode`). CPU and GPU share this capacity. BIOS reservations can make Linux `MemTotal` smaller.
- A regular account with sudo access and connectivity to Ubuntu package repositories, GitHub, and Hugging Face.
- At least **150 GiB free** on the model filesystem for this first-install workflow. This is a conservative local requirement, not the exact download size. Use a local NVMe SSD.
- A functioning AMD host driver and GPU device access. The helper does not install GPU drivers or change BIOS, kernel boot arguments, firewall rules, or GPU permissions. Consult the upstream Strix Halo guide if the plan reports an unavailable backend.

Start at 32K with other memory-heavy applications closed. Guidance for 64 GB PCs with separate discrete GPU memory does not prove a comfortable fit in a 64 GB unified pool. A completed download does not establish that the engine started.

## Quick start on Ubuntu

```bash
git clone https://github.com/VZMORE/strata-qwen38-64gb-ubuntu.git
cd strata-qwen38-64gb-ubuntu
less deploy-strata-iq3s.sh
bash deploy-strata-iq3s.sh
```

The script may request your sudo password. It checks hardware and storage, installs STRATA Terminal, prints a launch plan, and saves that plan to `~/.local/share/strata/iq3s-plan.json`. Confirm the requested model, engine, memory estimate, and storage location. Type `DEPLOY` to start model acquisition. Keep the session alive during acquisition; a persistent terminal session such as tmux is useful.

The helper uses the latest upstream installer. Record `strata --version` and keep the plan when reporting a problem.

## Deploy over SSH

From macOS or Linux, after cloning this repository:

```bash
scp deploy-strata-iq3s.sh user@HOST:~/deploy-strata-iq3s.sh
ssh -t user@HOST 'bash ~/deploy-strata-iq3s.sh'
```

From Windows PowerShell:

```powershell
scp .\deploy-strata-iq3s.sh user@HOST:~/deploy-strata-iq3s.sh
ssh -t user@HOST 'bash ~/deploy-strata-iq3s.sh'
```

Replace `user@HOST` with your account and host. `ssh -t` provides a terminal for sudo and the deployment prompt.

## Configuration

```bash
STRATA_DATA_DIR=/mnt/nvme/Strata-data bash deploy-strata-iq3s.sh
STRATA_CONTEXT=16k bash deploy-strata-iq3s.sh
```

Use a persistently mounted directory writable by the deployment account.

| Variable | Meaning |
| --- | --- |
| `STRATA_DATA_DIR` | Model directory; default `~/Strata-data` |
| `STRATA_STATE_DIR` | Helper plan directory; default `~/.local/share/strata` |
| `STRATA_CONTEXT` | Requested context; default `32k` |
| `HF_ENDPOINT` | Endpoint override; defaults to the official Hugging Face service |
| `STRATA_AUTO_CONFIRM=1` | Skip the helper prompt after independently reviewing the plan |

The auto-confirm setting does not bypass sudo authentication. Existing deployments are not automatically restarted. The helper requires 150 GiB free on every invocation; after a partial download, inspect the plan and resume acquisition through STRATA directly if less space remains.

## Remote API access

Keep the API local and forward it over SSH:

```bash
ssh -N -L 8080:127.0.0.1:8080 user@HOST
```

Use `http://127.0.0.1:8080/v1` as the client API base URL while the tunnel stays open. If local port 8080 is busy, forward `18080:127.0.0.1:8080` and use port 18080 in your client. Use the configured API key if STRATA enables authentication; the helper does not intentionally disable it.

## Check, stop, and restart

```bash
strata launch --status
strata doctor --live
curl -fsS http://127.0.0.1:8080/health
curl -fsS http://127.0.0.1:8080/v1/models

strata launch --stop
strata launch --preset 'Qwen38-Flash-Next-IQ3_S-64GB' --no-tui
```

Add the configured authorization header to protected requests. The script checks service endpoints but does not run a generation benchmark or verify output quality. Send a real prompt and observe memory use before relying on the deployment. Automatic startup at boot is not configured.

## Troubleshooting

- **Memory check fails:** inspect `sudo dmidecode --type 17`; some firmware omits or duplicates records. Resolve the mismatch before proceeding.
- **GPU check fails:** verify the SKU and firmware. This helper targets one PCI ID and does not silently select another Radeon backend.
- **No usable GPU engine:** check the upstream guide, driver, `/dev/kfd` and render-device access, and STRATA version. Downloaded weights alone are not deployment success.
- **Out of memory or unstable generation:** stop STRATA, close other applications, and retry at 16K. If IQ3_S remains unreliable, explicitly choose a smaller quantization through STRATA after reviewing its plan. This helper never silently changes your model.
- **Health checks fail:** inspect launch status and doctor output, port conflicts, and API-key requirements.
- **Acquisition interrupted:** inspect the plan and resume through STRATA; preserve existing model data.

For issues, include actual CPU/GPU, Ubuntu and kernel versions, STRATA version, backend, context, and a redacted plan or error. Remove credentials and private paths from logs.

## License and attribution

The runbook and helper are MIT licensed. STRATA, its dependencies, and Qwen weights retain their own licenses. This is a community deployment helper, not an official STRATA or Qwen release.

## Upstream references

- [STRATA](https://github.com/Niko1221/Strata)
- [Strix Halo guide](https://github.com/Niko1221/Strata/blob/main/docs/STRIX_HALO.md)
- [Terminal launch guide](https://github.com/Niko1221/Strata/blob/main/docs/TERMINAL_LAUNCH.md)
- [AI setup guide](https://github.com/Niko1221/Strata/blob/main/docs/AI_SETUP.md)
- [Qwen3.8-Flash-Next](https://github.com/QwenLM/Qwen3.8-Flash-Next)
