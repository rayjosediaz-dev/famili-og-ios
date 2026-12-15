#!/usr/bin/env python3
"""Panther route entry and menu-background release checks."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
main = (ROOT / "main.m").read_text(encoding="utf-8")
ui = (ROOT / "WQUI.m").read_text(encoding="utf-8")
header = (ROOT / "WQUI.h").read_text(encoding="utf-8")

gate = main.split("@implementation WQPantherGateViewController", 1)[1].split("\n@end", 1)[0]
folder = main.split("@implementation WQDirViewController", 1)[1].split("\n@end", 1)[0]
assert 'UITextField *_routeField;' in gate
assert 'Ruta de acceso' in gate
assert '_routeField.hidden = !yes;' in gate
assert 'if (textField == _routeField) [self goToPath];' in gate
assert 'wq_go_to_path_open(self, typedPath,' in gate
assert 'wq_present_go_to_path(self,' not in gate, "License screen must not present the old route selection sheet."
assert 'pathForResource:@"menu" ofType:@"jpg" inDirectory:@"PantherBackgrounds"' in folder
assert 'wq_set_table_wallpaper(self.tableView, background);' in folder
assert 'background.contentMode = UIViewContentModeScaleAspectFill;' in folder
assert 'background.contentMode = UIViewContentModeScaleAspectFit;' not in folder
assert '_wallpaper.contentMode = UIViewContentModeScaleAspectFill;' in gate
assert '_wallpaper.contentMode = authorized ? UIViewContentModeScaleAspectFit' not in gate
assert 'cell.backgroundColor = [UIColor clearColor];' in folder
assert 'table.backgroundView.tag != 0x50414E54' in ui
assert 'void wq_set_table_wallpaper(UITableView *table, UIView *wallpaper)' in ui
assert 'void wq_set_table_wallpaper(UITableView *table, UIView *wallpaper);' in header
assert (ROOT / "PantherBackgrounds/menu.jpg").is_file()
assert (ROOT / "PantherBackgrounds/login.jpg").is_file()
assert 'https://panther-servidor.onrender.com' in main
assert 'requestPath:@"/v1/license/status"' in main
print("Panther manual path and nested wallpaper checks passed.")
