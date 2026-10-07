"""Kirjoittaa Robot Frameworkin output.xml:stä summary.txt-yhteenvedon (testing-standards.md luku 6)."""
import subprocess
import sys
from datetime import datetime
from pathlib import Path

from robot.api import ExecutionResult


def git(*args: str) -> str:
    return subprocess.run(["git", *args], capture_output=True, text=True).stdout.strip()


def run_times(suite) -> list[str]:
    if suite.start_time:
        return [f"Ajo:          {suite.start_time:%Y-%m-%d %H:%M:%S} - {suite.end_time:%H:%M:%S}"]
    # Yhdistetyllä raportilla ei ole omaa ajoaikaa, joten näytetään testityypeittäin.
    return [
        f"Ajo ({child.name}):{' ' * max(1, 8 - len(child.name))}{child.start_time:%Y-%m-%d %H:%M:%S} - {child.end_time:%H:%M:%S}"
        f" ({child.statistics.passed}/{child.statistics.total} läpi)"
        for child in suite.suites
    ]


def summarize(output: Path, title: str) -> str:
    result = ExecutionResult(str(output))
    stats = result.statistics.total
    failed = []

    def walk(suite):
        for test in suite.tests:
            if test.status == "FAIL":
                failed.append((test.longname, test.message.strip()))
        for child in suite.suites:
            walk(child)

    walk(result.suite)
    dirty = "kyllä" if git("status", "--porcelain", "--untracked-files=no") else "ei"
    lines = [
        title,
        "=" * len(title),
        f"Muodostettu:  {datetime.now():%Y-%m-%d %H:%M:%S}",
        *run_times(result.suite),
        f"Commit:       {git('rev-parse', '--short', 'HEAD')} (commitoimattomia muutoksia: {dirty})",
        "",
        f"Tulos:        {'PASSED' if stats.failed == 0 else 'FAILED'}",
        f"Testejä:      {stats.total}",
        f"Läpi:         {stats.passed}",
        f"Hylätty:      {stats.failed}",
        f"Ohitettu:     {stats.skipped}",
        "",
    ]
    if failed:
        lines.append("Epäonnistuneet testit (luokittelu: tester-agentti)")
        lines.append("-" * 50)
        for i, (name, message) in enumerate(failed, 1):
            lines.append(f"T{i} {name}")
            lines.append(f"   {message}")
    else:
        lines.append("Epäonnistuneita testejä ei ole.")
    return "\n".join(lines) + "\n"


if __name__ == "__main__":
    out_dir = Path(sys.argv[1])
    title = sys.argv[2] if len(sys.argv) > 2 else "Testiajon yhteenveto"
    text = summarize(out_dir / "output.xml", title)
    (out_dir / "summary.txt").write_text(text, encoding="utf-8")
    print(text)
