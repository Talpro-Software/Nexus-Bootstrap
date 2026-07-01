# Nexus-Bootstrap

Public bootstrap for the **Xceed365 Nexus** Kilo Code config (which lives in the
private [`Talpro-Software/Nexus`](https://github.com/Talpro-Software/Nexus) repo).

It holds a single file — **`setup.ps1`** — so a fresh machine can fetch and run it
*before* it has the private repo. The script then installs git / GitHub CLI / Kilo,
signs you into GitHub, clones the config into `~/.config/kilo`, and stores your
`NEXUS_API_KEY`.

## Run it (Windows PowerShell)

```powershell
iwr https://raw.githubusercontent.com/Talpro-Software/Nexus-Bootstrap/main/setup.ps1 -OutFile "$env:TEMP\nexus-setup.ps1"; powershell -ExecutionPolicy Bypass -File "$env:TEMP\nexus-setup.ps1"
```

You still need access to the private `Talpro-Software/Nexus` repo — the script clones
it. If you get *"repository not found,"* ask the repo owner to grant you access.

> This repo must stay **public** so the one-liner works without auth. It contains no
> secrets (the key is prompted at runtime; the private clone uses each dev's own
> GitHub login). `setup.ps1` mirrors the copy in the main Nexus repo — keep them in sync.
