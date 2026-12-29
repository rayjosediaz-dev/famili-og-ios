#!/usr/bin/env python3
"""Panther Apps entry and menu-background release checks."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
main = (ROOT / "main.m").read_text(encoding="utf-8")
ui = (ROOT / "WQUI.m").read_text(encoding="utf-8")
header = (ROOT / "WQUI.h").read_text(encoding="utf-8")

gate = main.split("@implementation WQPantherGateViewController", 1)[1].split("\n@end", 1)[0]
folder = main.split("@implementation WQDirViewController", 1)[1].split("\n@end", 1)[0]
assert 'UIButton *_appsButton;' in gate
assert '_appsButton.hidden = !yes;' in gate
assert 'if (firstAuthorization) [self openApps];' in gate
assert 'WQAppsViewController *apps = [WQAppsViewController new];' in gate
assert 'pushViewController:apps animated:YES' in gate
assert 'apps.pantherOpenPatches = ^{' in gate
assert 'owner.navigationController.topViewController != source' in gate
assert 'owner->_licenseHasExpiry && !owner->_licensePermanent' in gate
assert 'owner.navigationController pushViewController:[WQPantherFilesViewController new]' in gate
assert 'if (!_authorized || _checking || self.navigationController.topViewController != self) return;' in gate
assert 'popToRootViewControllerAnimated:NO' in gate
assert '_routeField' not in gate
assert 'Mis rutas guardadas' not in gate
assert 'wq_present_go_to_path(self,' not in gate
assert 'UIImage *wallpaper = wq_panther_itachi_wallpaper();' in folder
assert 'pathForResource:@"itachi" ofType:@"jpg" inDirectory:@"PantherBackgrounds"' in main
assert 'CGImageCreateWithImageInRect(original, crop)' in main
assert 'CGContextDrawRadialGradient(context, glow, eye, 0, eye, radius, 0)' in main
assert '_wallpaper.image = authorized ? wq_panther_itachi_wallpaper()' in gate
assert '_licenseInfo.hidden = !yes;' in gate
assert 'scheduledTimerWithTimeInterval:1 repeats:YES' in gate
assert '[self updateLicenseFromPayload:payload];' in gate
assert 'NSRunLoopCommonModes' in gate
assert '_licenseInfo.textColor = [UIColor colorWithRed:0.07 green:0.57 blue:1.0 alpha:1];' in gate
assert '_heading.text = @"JXR Famili OG";' in gate
assert 'blink.autoreverses = YES;' in gate
assert 'wq_set_table_wallpaper(self.tableView, background);' in folder
assert 'background.contentMode = UIViewContentModeScaleAspectFill;' in folder
assert 'background.contentMode = UIViewContentModeScaleAspectFit;' not in folder
assert '_wallpaper.contentMode = UIViewContentModeScaleAspectFill;' in gate
assert '_wallpaper.contentMode = authorized ? UIViewContentModeScaleAspectFit' not in gate
assert 'cell.backgroundColor = [UIColor clearColor];' in folder
assert 'return _error ? 1 : (NSInteger)_items.count;' in folder
assert 'table.backgroundView.tag != 0x50414E54' in ui
assert 'void wq_set_table_wallpaper(UITableView *table, UIView *wallpaper)' in ui
assert 'void wq_set_table_wallpaper(UITableView *table, UIView *wallpaper);' in header
assert (ROOT / "PantherBackgrounds/menu.jpg").is_file()
assert (ROOT / "PantherBackgrounds/login.jpg").is_file()
assert 'https://panther-servidor.onrender.com' in main
assert 'requestPath:@"/v1/license/status"' in main
apps = (ROOT / "WQApps.m").read_text(encoding="utf-8")
patches = (ROOT / "WQPantherFiles.m").read_text(encoding="utf-8")
assert 'action:@selector(openPantherPatches)' in apps
assert 'if (self.pantherOpenPatches) self.pantherOpenPatches();' in apps
assert 'pickDestinationType:UTTypeFolder' in patches
assert 'initForOpeningContentTypes:@[type] asCopy:NO' in patches
assert '![name containsString:@"/"]' in patches
assert 'URLByAppendingPathComponent:fileName isDirectory:NO' in patches
assert 'patch[@"destinationFileName"] = fileName' in patches
assert 'patch[@"destinationBookmark"] = bookmark' in patches
assert patches.count('authorizedTarget:destination directory:[patch[@"destinationIsDirectory"] boolValue]') == 2
assert 'startAccessingSecurityScopedResource' in patches
assert 'wq_grant(' not in patches
assert '/private/var/mobile/Containers/' not in patches
print("Panther Apps entry, authorized patch destinations and nested wallpaper checks passed.")
