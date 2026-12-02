"""Two-way sync between the LaTeX mirror (thesis_overleaf/) and its Overleaf project, through git.

Overleaf is treated like a git remote. The ref `overleaf/main` (refs/remotes/overleaf/main, local
only) is a commit whose thesis_overleaf/ tree is what Overleaf held when it was last looked at:

    status   fetch, then show what is incoming, outgoing, uncommitted, and what to do next
    fetch    download the project and record its state as a commit on overleaf/main
    merge    git-merge overleaf/main into the current branch (the advisor's edits)
    push     upload what HEAD changed in thesis_overleaf/, check Overleaf now equals HEAD,
             compile there, then check content parity with the Typst PDF (--no-verify skips that).
             Refused while the two sources differ (mirror.py check); --held lets through
             differences Overleaf already has and nobody touched since the last sync
    verify   build the Typst PDF, fetch the Overleaf PDF, run parity.py
    comments list open comments and waiting tracked changes, each with its Typst line

Standard library only. Run from anywhere inside the repository:
    uv run --no-project python thesis/tools/overleaf_sync.py status

Exit codes: 0 done; 2 local work needed first (commit, merge); 3 merge conflict; 4 not signed in
to Overleaf (the author runs `olcli auth --cookie`); 5 Overleaf differs from HEAD after the
upload; 6 Overleaf compile failed or has undefined references; 7 the two sources or the two PDFs
differ in content; 8 fetch, merge or push without --user-asked; 1 other.

fetch, merge and push run only when the user asked for a sync: they need --user-asked "<the
user's own words>". status, comments and verify are read-only and need nothing.
"""

import argparse
import datetime
import json
import os
import shutil
import subprocess
import sys
import zipfile
from pathlib import Path

PROJECT = os.environ.get("OVERLEAF_PROJECT", "6b0aeee27c3fd7dafcfd201c")
REF = os.environ.get("OVERLEAF_REF", "refs/remotes/overleaf/main")
MIRROR = "thesis_overleaf"
TYPST = ("thesis/src", "thesis/figures", "thesis/assets")


def run(cmd, *, env=None, data=None, check=True, cwd=None):
    proc = subprocess.run(cmd, input=data, capture_output=True, env=env, cwd=cwd or ROOT)
    if check and proc.returncode:
        sys.exit(f"FAILED ({proc.returncode}): {' '.join(map(str, cmd))}\n{proc.stderr.decode('utf-8', 'replace')}")
    return proc


def git(*args, env=None, data=None, check=True) -> str:
    return run(["git", *args], env=env, data=data, check=check).stdout.decode("utf-8", "replace").strip()


ROOT = Path(subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True, check=True).stdout.strip())
WORK = ROOT / "thesis" / "build" / "overleaf"  # git-ignored (build/)


def olcli(*args, check=True):
    exe = shutil.which("olcli") or sys.exit("olcli is not on PATH: npm install -g @aloth/olcli@0.19.0")
    proc = run([exe, *args], check=False)
    out = proc.stdout.decode("utf-8", "replace") + proc.stderr.decode("utf-8", "replace")  # stdout first
    if proc.returncode == 4:
        print("Not signed in to Overleaf (or the session expired). The author runs, in their own terminal:\n"
              "    olcli auth --cookie\nNever ask for, print or pass the cookie.")
        sys.exit(4)
    if check and proc.returncode:
        sys.exit(f"olcli {' '.join(args)} failed ({proc.returncode}):\n{out}")
    return proc.returncode, out


def exists(rev: str) -> bool:
    return run(["git", "rev-parse", "--verify", "-q", rev], check=False).returncode == 0


def is_ancestor(a: str, b: str) -> bool:
    return run(["git", "merge-base", "--is-ancestor", a, b], check=False).returncode == 0


def names(a: str, b: str = None, *paths) -> list:
    """(status, path) pairs that differ between two commits, or between a commit and the work tree."""
    out = git("diff", "--name-status", "--no-renames", a, *([b] if b else []), "--", *(paths or (MIRROR,)))
    return [tuple(line.split("\t", 1)) for line in out.splitlines() if line]


def mirror_of(rev: str) -> str:
    """Hash of the thesis_overleaf/ tree in a commit ('' when the commit has none)."""
    proc = run(["git", "rev-parse", "--verify", "-q", f"{rev}:{MIRROR}"], check=False)
    return proc.stdout.decode().strip() if proc.returncode == 0 else ""


def remote_mirror() -> str:
    """Download the Overleaf project and return it as a git tree (the future thesis_overleaf/)."""
    WORK.mkdir(parents=True, exist_ok=True)
    archive, dest = WORK / "remote.zip", WORK / "remote"
    olcli("zip", PROJECT, "-o", str(archive))
    shutil.rmtree(dest, ignore_errors=True)
    with zipfile.ZipFile(archive) as z:
        for info in z.infolist():
            if dest.resolve() not in (dest / info.filename).resolve().parents:
                sys.exit(f"unsafe path in the Overleaf archive: {info.filename}")
        z.extractall(dest)
    files = sorted(p for p in dest.rglob("*") if p.is_file())
    if not files:
        sys.exit("The Overleaf project came back empty. Nothing recorded.")
    # hash-object applies the repository's attributes, so line ends are stored as git stores them.
    shas = git("hash-object", "-w", "--stdin-paths",
               data="\n".join(p.relative_to(ROOT).as_posix() for p in files).encode()).split()
    index = WORK / "index"
    index.unlink(missing_ok=True)
    env = {**os.environ, "GIT_INDEX_FILE": str(index)}
    git("update-index", "-z", "--index-info", env=env,
        data=b"\0".join(f"100644 blob {sha}\t{p.relative_to(dest).as_posix()}".encode() for sha, p in zip(shas, files)) + b"\0")
    return git("write-tree", env=env)


def record(mirror: str, parent: str) -> str:
    """A commit on top of `parent` whose only change is that thesis_overleaf/ is the given tree."""
    index = WORK / "index"
    index.unlink(missing_ok=True)
    env = {**os.environ, "GIT_INDEX_FILE": str(index)}
    git("read-tree", parent, env=env)
    git("rm", "-r", "-q", "-f", "--cached", "--ignore-unmatch", MIRROR, env=env)
    git("read-tree", f"--prefix={MIRROR}/", mirror, env=env)
    stamp = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d %H:%M UTC")
    who = {"GIT_AUTHOR_NAME": "Overleaf", "GIT_AUTHOR_EMAIL": "overleaf@invalid",
           "GIT_COMMITTER_NAME": "Overleaf", "GIT_COMMITTER_EMAIL": "overleaf@invalid"}
    return git("commit-tree", git("write-tree", env=env), "-p", git("rev-parse", parent),
               "-m", f"overleaf: remote state fetched {stamp}", env={**os.environ, **who})


def fetch(quiet=False, base=None) -> bool:
    """Record Overleaf's current state on REF. True when it changed since the last fetch."""
    say = (lambda *_: None) if quiet else print
    mirror = remote_mirror()
    if base or not exists(REF):
        # First fetch here: find the commit Overleaf was last equal to. It becomes the merge base.
        if not base:
            for rev in git("rev-list", "HEAD", "--", MIRROR).split():
                if mirror_of(rev) == mirror:
                    git("update-ref", REF, rev)
                    say(f"fetch: Overleaf equals commit {rev[:8]}; overleaf/main starts there.")
                    return False
            print("fetch: no commit on this branch has the thesis_overleaf/ that Overleaf holds, so git cannot\n"
                  "tell which side changed. The author names the commit the mirror was last pushed from:\n"
                  "    overleaf_sync.py fetch --base <commit>\n"
                  "Commits that changed thesis_overleaf/, newest first, and how Overleaf differs from each:")
            for rev in git("rev-list", "-3", "HEAD", "--", MIRROR).split():
                diff = git("diff", "--name-status", "--no-renames", mirror_of(rev), mirror).splitlines()
                print(f"  {git('log', '-1', '--format=%h %ad %s', '--date=short', rev)}: {len(diff)} file(s) differ")
                for line in diff[:8]:
                    print("      " + line.replace("\t", "  "))
            print("A wrong base makes git read our edits as the advisor's, or the reverse. Do not guess it.")
            sys.exit(2)
        if mirror_of(base) == mirror:
            git("update-ref", REF, git("rev-parse", base))
            return False
        git("update-ref", REF, record(mirror, base))
        say(f"fetch: recorded Overleaf's state on top of {base}.")
        return True
    if mirror == mirror_of(REF):
        say("fetch: Overleaf is unchanged since the last fetch.")
        return False
    if mirror == mirror_of("HEAD") and is_ancestor(REF, "HEAD"):
        git("update-ref", REF, "HEAD")  # someone uploaded exactly HEAD by other means
        say("fetch: Overleaf equals HEAD.")
        return False
    if not is_ancestor(REF, "HEAD"):
        # The recorded state may since have been committed on this branch as it was (the first
        # commit of the mirror, or a rebase). That commit is then the true base: move onto it.
        for rev in git("rev-list", "HEAD", "--", MIRROR).split():
            if mirror_of(rev) == mirror_of(REF):
                git("update-ref", REF, rev)
                break
    old = git("rev-parse", REF)
    commit = record(mirror, old)
    git("update-ref", REF, commit)
    say(f"fetch: Overleaf changed; recorded as {commit[:8]} on overleaf/main:")
    for st, path in names(old, commit):
        say(f"    {st}  {path}")
    return True


def state() -> dict:
    mb = git("merge-base", "HEAD", REF)
    return {
        "has_mirror": exists(f"HEAD:{MIRROR}"),
        "incoming": [] if is_ancestor(REF, "HEAD") else names(mb, REF),
        "outgoing": names(mb, "HEAD"),
        "dirty": [l for l in git("status", "--porcelain", "--", MIRROR).splitlines() if l],
        "typst": names(mb, None, *TYPST),
        "base": mb,
    }


def worktree_mirror() -> str:
    """thesis_overleaf/ as it is on disk, as a git tree (ignored files left out)."""
    index = WORK / "wt-index"
    index.unlink(missing_ok=True)
    env = {**os.environ, "GIT_INDEX_FILE": str(index)}
    git("add", "-A", "--", MIRROR, env=env)
    return git("write-tree", f"--prefix={MIRROR}/", env=env)


def need_mirror():
    """Make sure the branch has a commit with thesis_overleaf/ in it: the baseline of the sync.

    Missing on a branch where the mirror was never committed. The baseline is then committed here,
    with thesis_overleaf/ as Overleaf last held it, so that git can tell edits made on Overleaf from
    edits made here. Only thesis_overleaf/ goes into that commit, and the work tree is not touched:
    whatever differs on disk afterwards (a port already made, say) shows as an uncommitted change.
    """
    if exists(f"HEAD:{MIRROR}"):
        return
    WORK.mkdir(parents=True, exist_ok=True)
    if exists(REF):
        base, how = mirror_of(REF), "as last recorded from Overleaf"
    else:
        remote, local = remote_mirror(), (worktree_mirror() if (ROOT / MIRROR).is_dir() else "")
        if local and local != remote:
            # Nothing recorded and the copy on disk differs from Overleaf: git cannot tell whose edits
            # those are. This is the one case the author has to settle.
            print("thesis_overleaf/ was never committed, Overleaf's state was never recorded on this machine, and the\n"
                  "copy on disk differs from Overleaf in:")
            for line in git("diff", "--name-status", "--no-renames", remote, local).splitlines():
                print("    " + line.replace("\t", "  "))
            print("Ask the author which side holds the latest text. Do not guess: a wrong baseline makes git read\n"
                  "our edits as the advisor's, or the reverse.")
            sys.exit(2)
        base, how = remote, "as Overleaf holds it now"
    index = WORK / "base-index"
    index.unlink(missing_ok=True)
    env = {**os.environ, "GIT_INDEX_FILE": str(index)}
    git("read-tree", "HEAD", env=env)
    git("rm", "-r", "-q", "-f", "--cached", "--ignore-unmatch", MIRROR, env=env)
    git("read-tree", f"--prefix={MIRROR}/", base, env=env)
    head = git("rev-parse", "HEAD")
    commit = git("commit-tree", git("write-tree", env=env), "-p", head,
                 "-m", f"sync(overleaf): baseline, thesis_overleaf/ {how}")
    git("update-ref", "-m", "overleaf_sync: baseline", "HEAD", commit, head)
    git("reset", "-q", "--", MIRROR)  # the index follows the new commit for thesis_overleaf/ only
    if not (ROOT / MIRROR).is_dir():
        git("checkout", "--", MIRROR)
    git("update-ref", REF, commit)
    print(f"baseline: committed thesis_overleaf/ {how} as {commit[:8]} (local commit, nothing sent).")


def need_clean():
    dirty = git("status", "--short", "--", MIRROR)
    if dirty:
        print("Uncommitted changes in thesis_overleaf/. Commit them (with the Typst side they mirror), then run\n"
              "this again. Committing is part of the sync: do not ask the author to do it.\n" + dirty)
        sys.exit(2)


def in_step(since: str):
    """mirror.py check: (0 agree | 1 differences to port | 5 only standing differences, its output)."""
    proc = run([sys.executable, str(ROOT / "thesis/tools/mirror.py"), "check", "--since", since], check=False)
    lines = proc.stdout.decode("utf-8", "replace").strip().splitlines()
    return proc.returncode, [l for l in lines if " blocks, " not in l]


def cmd_status(_):
    need_mirror()
    fetch(quiet=True)
    s = state()
    step, step_lines = in_step(s["base"])
    rc, out = olcli("comments", "list", PROJECT, "--status", "open", "--changes", "--json", check=False)
    try:
        review = json.JSONDecoder().raw_decode(out[out.index("{"):])[0] if rc == 0 else {}
        comments, tracked = len(review["comments"]), len(review["changes"])
    except (ValueError, KeyError):
        comments = tracked = "?"
    print(f"Overleaf state  overleaf/main = {git('log', '-1', '--format=%h %s', REF)}")
    print(f"Last sync point {git('log', '-1', '--format=%h %s', s['base'])}")
    for title, key in (("INCOMING  on Overleaf, not merged here", "incoming"),
                       ("OUTGOING  committed in thesis_overleaf/, not on Overleaf", "outgoing"),
                       ("UNCOMMITTED in thesis_overleaf/", "dirty")):
        print(f"{title}: {len(s[key])}")
        for item in s[key]:
            print("    " + (item if isinstance(item, str) else "  ".join(item)))
    print("TYPST and thesis_overleaf/ (work tree): " + ("in step" if step == 0 else step_lines[-1].replace("mirror check: ", "")))
    for line in step_lines[:-1]:
        print("    " + line)
    print(f"Open comments on Overleaf: {comments}   Tracked changes waiting: {tracked}")
    print("NEXT:")
    if s["incoming"]:
        print("  1. overleaf_sync.py merge          takes the edits made on Overleaf\n"
              f"  2. mirror.py changed {s['base'][:8]}       lists the blocks to port, and any block changed on both sides\n"
              "  3. port, commit, overleaf_sync.py push")
    elif step == 1:
        print(f"  The two sources differ. mirror.py changed {s['base'][:8]} says which side changed in each block.\n"
              "  Port, commit both sides, then overleaf_sync.py push.")
    elif s["dirty"]:
        print("  Commit the changes in thesis_overleaf/ with their Typst side, then overleaf_sync.py push")
    elif s["outgoing"]:
        print("  overleaf_sync.py push" + ("" if step == 0 else " --held   (the standing differences stay; they wait for the author)"))
    elif step == 5:
        print("  Nothing to send. The standing differences wait for the author's decision.")
    else:
        print("  Nothing to do: Typst, thesis_overleaf/ and Overleaf are at the same sync point.")


def typst_line(path: str, line: int) -> str:
    """Where the Typst counterpart of a line of a mirror chapter is, as 'thesis/src/...:LINE'."""
    sys.path.insert(0, str(Path(__file__).parent))
    import mirror
    stem = Path(path).stem
    typ, tex = ROOT / mirror.TYP / f"{stem}.typ", ROOT / mirror.TEX / f"{stem}.tex"
    if not (path.startswith("chapters/") and typ.exists() and tex.exists()):
        return "no Typst counterpart (not a chapter)"
    for t, x in mirror.pair(mirror.blocks("typ", typ.read_text("utf-8")), mirror.blocks("tex", tex.read_text("utf-8"))):
        if x and x.line <= line < x.line + x.text.count("\n") + 1:
            return f"{mirror.TYP}/{stem}.typ:{t.line}" if t else "no Typst counterpart"
    return "no Typst counterpart"


def cmd_comments(_):
    """Open comments and waiting tracked changes, without names or addresses."""
    _, out = olcli("comments", "list", PROJECT, "--status", "open", "--changes", "--json")
    review = json.JSONDecoder().raw_decode(out[out.index("{"):])[0]
    private = {"user", "user_id", "email", "first_name", "last_name", "metadata"}
    for c in review["comments"]:
        print(f"comment {c['threadId']}  {MIRROR}/{c['path']}:{c.get('line', '?')}  ->  {typst_line(c['path'], c.get('line', 0))}")
        print(f"    on: {c.get('selectedText', '')[:120]!r}")
        for m in c.get("messages", []):
            print(f"    says: {m.get('content', '')}")
    for c in review["changes"]:
        shown = {k: v for k, v in c.items() if k not in private}
        where = typst_line(c.get("path", ""), c.get("line", 0)) if c.get("path") else ""
        print(f"tracked change {json.dumps(shown, ensure_ascii=False)}" + (f"  ->  {where}" if where else ""))
    print(f"{len(review['comments'])} open comment(s), {len(review['changes'])} tracked change(s) waiting.")


def cmd_fetch(args):
    fetch(base=args.base)


def cmd_merge(_):
    need_mirror()
    need_clean()
    fetch()
    if is_ancestor(REF, "HEAD"):
        print("merge: nothing to merge, overleaf/main is already part of HEAD.")
        return
    before = git("rev-parse", "HEAD")
    proc = run(["git", "merge", "--no-ff", "-m", "sync(overleaf): merge edits made on Overleaf", REF], check=False)
    if proc.returncode:
        conflicted = git("diff", "--name-only", "--diff-filter=U")
        print((proc.stdout + proc.stderr).decode("utf-8", "replace").strip())
        if conflicted:
            print("\nCONFLICT: both sides changed the same paragraph in:\n    " + conflicted.replace("\n", "\n    ")
                  + "\nShow the author both versions. Resolve only as they decide, then `git commit`."
                  "\n`git merge --abort` returns to the state before the merge.")
            sys.exit(3)
        sys.exit(1)
    print(f"merge: done. The edits made on Overleaf, word by word:\n    git diff --word-diff {before[:8]} HEAD -- {MIRROR}\n"
          f"The blocks to port to Typst:\n    mirror.py changed {before[:8]}")


def cmd_push(args):
    need_mirror()
    need_clean()
    fetch()
    if not is_ancestor(REF, "HEAD"):
        print("Overleaf has edits that are not merged here. Run: overleaf_sync.py merge")
        sys.exit(2)
    # Nothing goes out while the two sources disagree: the advisor would review text Typst does not
    # have. The one exception is a difference Overleaf already holds and nobody touched since (an
    # edit of the advisor's held for the author), and only when the caller says so with --held.
    step, step_lines = in_step(git("rev-parse", REF))
    if step == 1 or (step == 5 and not args.held):
        print("\n".join(step_lines))
        print("Not pushed: Typst and thesis_overleaf/ are not in step. Port the differences, commit, push again."
              + ("\nIf every one of them is an advisor's edit you are holding for the author: push --held" if step == 5 else ""))
        sys.exit(7)
    if step == 5:
        print("Held for the author (already on Overleaf, not in Typst):\n    " + "\n    ".join(step_lines[:-1]))
    changes = names(REF, "HEAD")
    stage = WORK / "upload"
    shutil.rmtree(stage, ignore_errors=True)
    for st, path in changes:
        rel = path[len(MIRROR) + 1:]
        if st == "D":
            olcli("delete", rel, PROJECT)
        else:  # upload the committed bytes, not the work-tree file (line ends as git stores them)
            src = stage / rel
            src.parent.mkdir(parents=True, exist_ok=True)
            src.write_bytes(run(["git", "cat-file", "blob", f"HEAD:{path}"]).stdout)
            olcli("upload", str(src), PROJECT, "--to", rel)
        print(f"    {st}  {rel}")
    if changes and remote_mirror() != mirror_of("HEAD"):
        fetch(quiet=True)
        print("Overleaf does not equal HEAD after the upload (an edit made there meanwhile, or a failed upload):")
        for st, path in names("HEAD", REF):
            print(f"    {st}  {path}")
        print("overleaf/main now records what Overleaf holds. Run status, merge if needed, push again.")
        sys.exit(5)
    git("update-ref", REF, "HEAD")
    print(f"push: {len(changes)} file(s) sent. Overleaf equals HEAD ({git('rev-parse', '--short', 'HEAD')}).")
    compile_remote()
    if step == 5:
        print("PDF comparison skipped: the two PDFs differ by the held edits until the author decides.")
    elif not args.no_verify:
        verify()


def compile_remote():
    rc, out = olcli("pdf", PROJECT, "-o", str(WORK / "main.pdf"), check=False)
    olcli("output", "log", "-p", PROJECT, "-o", str(WORK / "main.log"), check=False)
    log = (WORK / "main.log").read_text("utf-8", "replace").splitlines() if (WORK / "main.log").exists() else []
    errors = [i for i, l in enumerate(log) if l.startswith("!")]
    undefined = sorted({l for l in log if "Warning: Reference" in l or "Warning: Citation" in l})
    if rc or errors or undefined:
        print(f"Overleaf compile: FAILED ({len(errors)} error(s), {len(undefined)} undefined reference(s)). Log: {WORK / 'main.log'}")
        for i in errors[:5]:
            print("    " + " | ".join(log[i:i + 3]))
        for l in undefined[:10]:
            print("    " + l)
        sys.exit(6)
    print(f"Overleaf compile: clean. PDF: {WORK / 'main.pdf'}")


def verify():
    uv = shutil.which("uv") or sys.exit("uv is not on PATH")
    typst_pdf = WORK / "typst.pdf"
    proc = run([uv, "run", "--no-project", "--with", "typst", "python", "-c",
                "import sys, typst; typst.compile(sys.argv[1], output=sys.argv[2], root=sys.argv[3])",
                str(ROOT / "thesis/src/main.typ"), str(typst_pdf), str(ROOT / "thesis")], check=False)
    if proc.returncode:
        print("Typst build FAILED:\n" + proc.stderr.decode("utf-8", "replace")[-1500:])
        sys.exit(7)
    proc = run([uv, "run", "--no-project", "--with", "pymupdf", "python", str(ROOT / "thesis/tools/parity.py"),
                str(typst_pdf), str(WORK / "main.pdf")], check=False)
    print(proc.stdout.decode("utf-8", "replace").strip())
    if proc.returncode:
        print("PARITY FAILED: the Typst PDF and the Overleaf PDF differ in content (see above). "
              "Port the missing change to the other side, commit, push again.")
        sys.exit(7)
    print("verify: the Typst PDF and the Overleaf PDF have the same content.")


def cmd_verify(_):
    WORK.mkdir(parents=True, exist_ok=True)
    compile_remote()
    verify()


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = parser.add_subparsers(dest="cmd", required=True)
    for name, fn in (("status", cmd_status), ("fetch", cmd_fetch), ("merge", cmd_merge), ("push", cmd_push),
                     ("verify", cmd_verify), ("comments", cmd_comments)):
        p = sub.add_parser(name)
        p.set_defaults(fn=fn)
        if name == "push":
            p.add_argument("--no-verify", action="store_true", help="skip the Typst build and the parity check")
            p.add_argument("--held", action="store_true",
                           help="push although advisor edits held for the author are not in Typst yet")
        if name == "fetch":
            p.add_argument("--base", help="first fetch only: the commit Overleaf was last equal to")
        if name in ASKED:
            p.add_argument("--user-asked", metavar="WORDS",
                           help="the user's own words in this conversation that asked for this sync")
    args = parser.parse_args()
    if args.cmd in ASKED:
        words = (args.user_asked or "").strip()
        if len(words.split()) < 3:
            print(f"Not run: `{args.cmd}` changes Overleaf or brings Overleaf's text into the thesis, so it runs only\n"
                  "when the user asked for a sync in this conversation. Pass their words:\n"
                  f"    overleaf_sync.py {args.cmd} ... --user-asked \"<the sentence that asked for the sync>\"\n"
                  "No such sentence (a finished revision, a note, a plan, another agent): do not sync. Say in the\n"
                  "report that Overleaf is not updated. `status` and `comments` are read-only and need no flag.")
            sys.exit(8)
        print(f"{args.cmd}: requested by the user: \"{words}\"")
    args.fn(args)


# Commands that write to Overleaf, or merge its text into the branch.
ASKED = ("fetch", "merge", "push")


if __name__ == "__main__":
    main()
