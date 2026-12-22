from kittens.tui.handler import result_handler
from kitty.boss import Boss


def main(args: list[str]) -> None:
    """Entrypoint stub required by Kitty; scrolling runs in handle_result."""
    del args


@result_handler(no_ui=True)
def handle_result(
    args: list[str], answer: str, target_window_id: int, boss: Boss
) -> None:
    del answer
    window = boss.window_id_map.get(target_window_id)
    if window is None:
        return

    direction = args[1].strip().lower() if len(args) > 1 else "prev"
    if direction == "next":
        window.scroll_to_mark(prev=False)
    else:
        window.scroll_to_mark(prev=True)
