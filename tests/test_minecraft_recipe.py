"""Guard the Hynis recipe through the same loader used by the converter."""
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "engine"))
import patch_app


class MinecraftRecipe(unittest.TestCase):
    def test_recipe(self):
        recipe = patch_app.resolve_recipe(str(ROOT / "recipes"), "com.mojang.minecraftpe.hynis", "26.70")
        cfg = patch_app.load_recipe(recipe)
        for key in ("core_keychain", "core_keychain.public_key_refs", "core_keychain.report_missing_delete",
                    "core_keychain.session_ec_keys", "strip_dylibs", "quiet_key_repeat", "mouse_scroll_axis",
                    "mod_window_close", "mod_window_close.immediate_exit", "mod_window", "mod_window.hook_screen",
                    "mod_viewport", "mod_viewport.sorted_edges", "mod_viewport.black_background"):
            assert patch_app.is_on(cfg.get(key)), key
        for key in ("virtual_gamepad", "keyboard_touch"):
            assert not patch_app.is_on(cfg.get(key)), key
        assert cfg["strip_dylibs.remove"] == "libhynisloader.dylib"
        assert cfg["mod_viewport.controller"] == "minecraftpeViewControllerBase"
        assert patch_app.is_on(cfg.get("mod_window.resizable", "true"))
        assert not {"mod_window.aspect", "mod_window.screen"} & cfg.keys()


if __name__ == "__main__":
    unittest.main()
