"""Checkpoint directory handling after an unfinished training run"""

from pathlib import Path


def keep_saved_checkpoints(checkpoint_dir: Path, created: bool) -> None:
    """Remove the directory only if this run created it and nothing was saved in it"""
    if created:
        try:
            checkpoint_dir.rmdir()
            return
        except OSError:
            pass
    if checkpoint_dir.exists():
        print(f"Any checkpoints saved so far are in: {checkpoint_dir}\n")
