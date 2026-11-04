"""Package versioned application files and compiled assets, never local secrets."""
from pathlib import Path
import subprocess
import zipfile

root = Path(__file__).resolve().parent.parent
tracked = subprocess.check_output(["git", "ls-files", "-z"], cwd=root).decode().split("\0")
excluded = {".git", ".github", ".local-tools", ".agents", ".codex", ".neon", ".bundle", "test", "tmp", "log", "storage"}
files = []
for name in tracked:
    path = Path(name)
    if not name or path.parts[0] in excluded:
        continue
    # Assets are already compiled. Avoid detection as a Node application.
    if name in {"package.json", "yarn.lock", "Dockerfile", ".ruby-version"}:
        continue
    if any(part.startswith(".env") for part in path.parts) or path.suffix == ".key":
        continue
    if (root / path).is_file():
        files.append(path)
files.extend(path.relative_to(root) for path in (root / "public/assets").rglob("*") if path.is_file())
required = {Path("discloud.config"), Path("bin/discloud-start.rb"), Path("Gemfile.lock"), Path("public/assets/.manifest.json")}
if not required.issubset(files):
    raise SystemExit("Faltam arquivos de publicação. Adicione a configuração ao Git e compile os assets.")
archive = root / "tmp/arpg-discloud.zip"
archive.parent.mkdir(exist_ok=True)
with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED) as bundle:
    for path in sorted(set(files)):
        bundle.write(root / path, path.as_posix())
print(f"Pacote pronto: {archive} ({archive.stat().st_size // 1024} KB)")
