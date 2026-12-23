"""Bind external files inside one effect group only. No basename search across the client."""
from pathlib import Path


def choose(group: Path, model: Path, texture_name: str):
    # Source art sometimes embeds a Windows authoring path; never follow that path.
    # Only the last component is a **comparison string**, never an absolute I/O argument.
    basename=texture_name.replace('\\','/').rsplit('/',1)[-1].strip()
    desired=Path(basename).stem.casefold() if basename else ''
    candidates={}
    for p in group.iterdir():
        if p.is_symlink() or not p.is_file() or p.suffix.casefold()!='.dds':
            continue
        candidates.setdefault(p.stem.casefold(),[]).append(p)
    exact=candidates.get(desired,[]) if desired else []
    if len(exact)>1:return None,'ambiguous embedded basename in same effect directory'
    if exact:return exact[0],'embedded basename + same effect directory'
    # Existing same-C3-number fallback is a separate, weaker method. Never label as exact.
    fallback=candidates.get(model.stem.casefold(),[]) if model.stem.isdecimal() else []
    if len(fallback)>1:return None,'ambiguous same-number DDS in same effect directory'
    if fallback:return fallback[0],'same C3 file number in same effect directory (binding inferred)'
    return None,'missing locally: no matching embedded name or numbered DDS'
