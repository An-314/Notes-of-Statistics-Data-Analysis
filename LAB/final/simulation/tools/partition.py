"""运行一个 Geant4 分片，将输运日志与 ROOT 文件写入工作目录。"""
import subprocess
import tempfile
from pathlib import Path


def run_partition(binary, beam, count, seed, geometry_file, physics_list, output):
    """调用单进程输运引擎。先保存日志，成功退出后才发布完整的分片。"""
    output.parent.mkdir(parents=True, exist_ok=True)
    log = output.parent / "logs" / f"{output.stem}.log"
    log.parent.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=output.parent, prefix=f".{output.stem}-") as temp:
        candidate = Path(temp) / output.name
        command = [str(binary), str(beam.pdg), str(beam.energy), str(count), str(seed),
                   str(candidate), str(geometry_file), physics_list]
        staged_log = Path(temp) / "transport.log"
        with staged_log.open("w") as stream:
            completed = subprocess.run(command, stdout=stream, stderr=subprocess.STDOUT)
        staged_log.replace(log)
        if completed.returncode:
            raise RuntimeError(f"Geant4 exited with status {completed.returncode}. See {log}")
        candidate.replace(output)
