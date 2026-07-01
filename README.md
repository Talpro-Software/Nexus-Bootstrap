# Nexus-Bootstrap

Public bootstrap for the **Xceed365 Nexus** Kilo Code config (which lives in the
private [`Talpro-Software/Nexus`](https://github.com/Talpro-Software/Nexus) repo).

It holds the setup scripts so a fresh machine can fetch and run one *before* it has the
private repo. The script installs git / GitHub CLI / Kilo, signs you into GitHub,
clones the config into `~/.config/kilo`, and stores your `NEXUS_API_KEY`.

## Run it

**Windows** — PowerShell:
```powershell
iwr https://raw.githubusercontent.com/Talpro-Software/Nexus-Bootstrap/main/setup.ps1 -OutFile "$env:TEMP\nexus-setup.ps1"; powershell -ExecutionPolicy Bypass -File "$env:TEMP\nexus-setup.ps1"
```

**macOS / Linux** — Terminal:
```bash
curl -fsSL https://raw.githubusercontent.com/Talpro-Software/Nexus-Bootstrap/main/setup.sh -o /tmp/nexus-setup.sh && bash /tmp/nexus-setup.sh
```

You still need access to the private `Talpro-Software/Nexus` repo — the scripts clone
it. If you get *"repository not found,"* ask the repo owner to grant you access.

> This repo must stay **public** so the one-liners work without auth. It holds no
> secrets (the key is prompted at runtime; the private clone uses each dev's own GitHub
> login). `setup.ps1` / `setup.sh` mirror the copies in the main Nexus repo — keep them
> in sync.
