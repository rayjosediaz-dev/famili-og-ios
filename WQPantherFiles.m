// Local file profiles. All generated paths stay in this app's Documents/Parches.
// No WQAccess or cross-container file operations are used here.
#import <UIKit/UIKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

@interface WQPantherFilesViewController : UIViewController <UIDocumentPickerDelegate>
@end

@implementation WQPantherFilesViewController {
    UILabel *_status;
    UITextField *_routeField;
    UITextField *_nameField;
    UILabel *_routePrefix;
    UIButton *_pasteButton;
    UIButton *_localRouteButton;
    UIViewController *_patchListController;
    UILabel *_listStatus;
    UIStackView *_formStack;
    UIStackView *_listStack;
    NSMutableArray<NSMutableDictionary *> *_patches;
    BOOL _migrationBlocked;
    UIButton *_onButton;
    UIButton *_offButton;
    UIButton *_onMenu;
    UIButton *_offMenu;
    UIButton *_createButton;
    NSInteger _importSlot;
    // A selected file is staged in the app sandbox; folder selections use a
    // security-scoped bookmark, never an unapproved container path.
    NSURL *_selectedDestination;
    BOOL _selectedDestinationIsDirectory;
    NSMutableDictionary *_profile;
}

static NSString *const kProfile = @"PantherLocalPatch.v2";
static NSString *const kPatchList = @"PantherLocalPatch.list.v3";
static const unsigned long long kMaxFileSize = 128ULL * 1024 * 1024;

- (NSString *)storage {
    return [NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support/PantherLocalPatch"];
}
- (NSString *)root {
    return [NSHomeDirectory() stringByAppendingPathComponent:@"Documents/Parches"];
}
- (NSString *)source:(BOOL)on {
    return [[self storage] stringByAppendingPathComponent:on ? @"on.dat" : @"off.dat"];
}
- (NSString *)nameKey:(BOOL)on {
    return on ? @"onName" : @"offName";
}
- (void)save {
    [NSUserDefaults.standardUserDefaults setObject:[_profile copy] forKey:kProfile];
}
- (BOOL)ensureDirectory:(NSString *)path {
    NSFileManager *fm = NSFileManager.defaultManager;
    NSDictionary *attrs = [fm attributesOfItemAtPath:path error:nil];
    if (attrs) return [attrs[NSFileType] isEqual:NSFileTypeDirectory];
    if (![fm createDirectoryAtPath:path withIntermediateDirectories:NO attributes:nil error:nil]) return NO;
    return [[[fm attributesOfItemAtPath:path error:nil] objectForKey:NSFileType] isEqual:NSFileTypeDirectory];
}
- (BOOL)ensureStorage {
    NSString *parent = [[self storage] stringByDeletingLastPathComponent];
    return [self ensureDirectory:parent] && [self ensureDirectory:self.storage];
}
- (BOOL)validComponent:(NSString *)part {
    return part.length > 0 && part.length <= 200 && ![part hasPrefix:@"."] &&
        ![part containsString:@"\\"] && ![part containsString:@":"] &&
        [part rangeOfCharacterFromSet:NSCharacterSet.controlCharacterSet].location == NSNotFound;
}
// The path must be relative to the dedicated local output directory.
// Refuse existing symbolic links and non-directories on every component.
- (NSString *)targetForRoute:(NSString *)route createFolders:(BOOL)createFolders {
    if (![route isKindOfClass:NSString.class] || !route.length || route.length > 1000) return nil;
    NSArray<NSString *> *parts = [route componentsSeparatedByString:@"/"];
    if (parts.count > 12) return nil;
    for (NSString *part in parts) if (![self validComponent:part]) return nil;
    NSString *path = self.root;
    if (createFolders) { if (![self ensureDirectory:path]) return nil; }
    else if (![[NSFileManager.defaultManager attributesOfItemAtPath:path error:nil][NSFileType] isEqual:NSFileTypeDirectory]) return nil;
    for (NSUInteger i = 0; i + 1 < parts.count; i++) {
        path = [path stringByAppendingPathComponent:parts[i]];
        if (createFolders) { if (![self ensureDirectory:path]) return nil; }
        else if (![[NSFileManager.defaultManager attributesOfItemAtPath:path error:nil][NSFileType] isEqual:NSFileTypeDirectory]) return nil;
    }
    return [path stringByAppendingPathComponent:parts.lastObject];
}
- (NSData *)readRegular:(NSString *)path {
    NSDictionary *attrs = [NSFileManager.defaultManager attributesOfItemAtPath:path error:nil];
    if (![attrs[NSFileType] isEqual:NSFileTypeRegular] ||
        [attrs[NSFileSize] unsignedLongLongValue] > kMaxFileSize) return nil;
    return [NSData dataWithContentsOfFile:path options:0 error:nil];
}
- (BOOL)ready:(BOOL)on {
    NSDictionary *attrs = [NSFileManager.defaultManager attributesOfItemAtPath:[self source:on] error:nil];
    return [_profile[[self nameKey:on]] isKindOfClass:NSString.class] &&
        [attrs[NSFileType] isEqual:NSFileTypeRegular];
}
- (UILabel *)label:(NSString *)text size:(CGFloat)size color:(UIColor *)color {
    UILabel *label = [UILabel new];
    label.text = text;
    label.font = [UIFont systemFontOfSize:size weight:UIFontWeightMedium];
    label.textColor = color;
    label.numberOfLines = 0;
    return label;
}
- (UIButton *)button:(NSString *)title color:(UIColor *)color icon:(NSString *)icon {
    UIButtonConfiguration *config = [UIButtonConfiguration filledButtonConfiguration];
    config.title = title;
    config.baseBackgroundColor = color;
    config.baseForegroundColor = UIColor.whiteColor;
    config.cornerStyle = UIButtonConfigurationCornerStyleMedium;
    config.contentInsets = NSDirectionalEdgeInsetsMake(13, 12, 13, 12);
    if (icon.length) { config.image = [UIImage systemImageNamed:icon]; config.imagePadding = 8; }
    UIButton *button = [UIButton buttonWithConfiguration:config primaryAction:nil];
    [button.heightAnchor constraintGreaterThanOrEqualToConstant:48].active = YES;
    return button;
}
- (void)setTitle:(NSString *)title onButton:(UIButton *)button image:(NSString *)image {
    UIButtonConfiguration *config = button.configuration;
    config.title = title;
    config.image = [UIImage systemImageNamed:image];
    button.configuration = config;
}
- (UIView *)card:(NSString *)title body:(UIView *)body {
    UILabel *heading = [self label:title size:12 color:UIColor.lightGrayColor];
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[heading, body]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 10;
    stack.layoutMargins = UIEdgeInsetsMake(14, 14, 14, 14);
    stack.layoutMarginsRelativeArrangement = YES;
    stack.backgroundColor = [UIColor colorWithWhite:0.105 alpha:1];
    stack.layer.cornerRadius = 14;
    return stack;
}
- (UIView *)fileCard:(BOOL)on {
    UIButton *file = [self button:@"Importar archivo" color:[UIColor colorWithWhite:0.16 alpha:1] icon:@"doc"];
    file.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeading;
    [file addTarget:self action:on ? @selector(importOn) : @selector(importOff) forControlEvents:UIControlEventTouchUpInside];
    UIButton *menu = [self button:@"" color:[UIColor colorWithWhite:0.16 alpha:1] icon:@"ellipsis"];
    [menu.widthAnchor constraintEqualToConstant:48].active = YES;
    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[file, menu]];
    row.axis = UILayoutConstraintAxisHorizontal;
    row.spacing = 8;
    if (on) { _onButton = file; _onMenu = menu; }
    else { _offButton = file; _offMenu = menu; }
    return [self card:on ? @"ARCHIVO DE ENCENDIDO" : @"ARCHIVO DE APAGADO" body:row];
}

- (void)savePatches {
    [NSUserDefaults.standardUserDefaults setObject:[_patches copy] forKey:kPatchList];
}
- (NSString *)patchDirectory:(NSDictionary *)patch {
    NSString *identifier = patch[@"id"];
    if (![identifier isKindOfClass:NSString.class] || ![[NSUUID alloc] initWithUUIDString:identifier]) return nil;
    return [[self.storage stringByAppendingPathComponent:@"Profiles"] stringByAppendingPathComponent:identifier];
}
- (NSString *)patchFile:(NSDictionary *)patch name:(NSString *)name {
    return [[self patchDirectory:patch] stringByAppendingPathComponent:name];
}
- (BOOL)copyDraftToPatch:(NSDictionary *)patch includeBackup:(BOOL)includeBackup {
    if (![self ensureStorage] || ![self ensureDirectory:[self.storage stringByAppendingPathComponent:@"Profiles"]]) return NO;
    NSString *directory = [self patchDirectory:patch];
    if (!directory || ![NSFileManager.defaultManager createDirectoryAtPath:directory withIntermediateDirectories:NO attributes:nil error:nil]) return NO;
    BOOL ok = YES;
    for (NSString *name in includeBackup ? @[@"on.dat", @"off.dat", @"original.dat"] : @[@"on.dat", @"off.dat"]) {
        NSData *bytes = [self readRegular:[self.storage stringByAppendingPathComponent:name]];
        if (!bytes || ![bytes writeToFile:[directory stringByAppendingPathComponent:name] options:NSDataWritingAtomic error:nil]) {
            ok = NO;
            break;
        }
    }
    if (!ok) [NSFileManager.defaultManager removeItemAtPath:directory error:nil];
    return ok;
}
- (void)migrateLegacy {
    NSString *route = _profile[@"route"];
    if (![route isKindOfClass:NSString.class]) return;
    for (NSDictionary *patch in _patches) {
        if ([patch[@"route"] isEqualToString:route] && [patch[@"legacy"] boolValue]) {
            [_profile removeObjectsForKeys:@[@"route", @"active", @"originalExists"]];
            [self save];
            return;
        }
    }
    NSMutableDictionary *patch = [@{@"id": NSUUID.UUID.UUIDString,
        @"name": route.lastPathComponent ?: @"Patch anterior", @"route": route,
        @"onName": _profile[@"onName"] ?: @"on.dat", @"offName": _profile[@"offName"] ?: @"off.dat",
        @"applied": @YES, @"active": @([_profile[@"active"] boolValue]),
        @"originalExists": @([_profile[@"originalExists"] boolValue]), @"legacy": @YES} mutableCopy];
    if (![self copyDraftToPatch:patch includeBackup:[patch[@"originalExists"] boolValue]]) {
        _migrationBlocked = YES;
        return;
    }
    [_patches addObject:patch];
    [self savePatches];
    [_profile removeObjectsForKeys:@[@"route", @"active", @"originalExists"]];
    [self save];
}
- (NSString *)normalizedRoute:(NSString *)input {
    NSString *route = [input stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    NSString *absolutePrefix = [self.root stringByAppendingString:@"/"];
    if ([route hasPrefix:absolutePrefix]) route = [route substringFromIndex:absolutePrefix.length];
    else if ([route hasPrefix:@"Documents/Parches/"]) route = [route substringFromIndex:@"Documents/Parches/".length];
    else if ([route hasPrefix:@"Parches/"]) route = [route substringFromIndex:@"Parches/".length];
    else if ([route hasPrefix:@"/"] || [route hasPrefix:@"Documents/"]) return nil;
    if (!route.length || route.length > 1000) return nil;
    NSArray<NSString *> *parts = [route componentsSeparatedByString:@"/"];
    if (parts.count > 12) return nil;
    for (NSString *part in parts) if (![self validComponent:part]) return nil;
    return route;
}
- (UITextField *)field:(NSString *)placeholder {
    UITextField *field = [UITextField new];
    field.placeholder = placeholder;
    field.textColor = UIColor.whiteColor;
    field.backgroundColor = [UIColor colorWithWhite:0.16 alpha:1];
    field.borderStyle = UITextBorderStyleRoundedRect;
    field.autocorrectionType = UITextAutocorrectionTypeNo;
    field.autocapitalizationType = UITextAutocapitalizationTypeNone;
    field.clearButtonMode = UITextFieldViewModeWhileEditing;
    [field.heightAnchor constraintEqualToConstant:48].active = YES;
    return field;
}
// A folder permission covers only a single explicitly named existing file.
// Do not interpret the name as a relative path or use it to traverse folders.
- (BOOL)validTargetFileName:(NSString *)name {
    return [name isKindOfClass:NSString.class] && [self validComponent:name] &&
        ![name containsString:@"/"];
}
- (NSString *)authorizedTarget:(NSURL *)destination directory:(BOOL)directory fileName:(NSString *)fileName {
    if (!destination.isFileURL) return nil;
    NSFileManager *fm = NSFileManager.defaultManager;
    NSURL *target = destination;
    if (directory) {
        if (![self validTargetFileName:fileName] ||
            ![[fm attributesOfItemAtPath:destination.path error:nil][NSFileType] isEqual:NSFileTypeDirectory]) return nil;
        target = [destination URLByAppendingPathComponent:fileName isDirectory:NO];
    }
    // External targets must already exist and must be regular files (not links,
    // directories or special files). The caller retains the system permission.
    NSDictionary *attrs = [fm attributesOfItemAtPath:target.path error:nil];
    if (![attrs[NSFileType] isEqual:NSFileTypeRegular] ||
        [attrs[NSFileSize] unsignedLongLongValue] > kMaxFileSize) return nil;
    return target.path;
}
- (void)updateRouteControls {
    BOOL folder = _selectedDestination && _selectedDestinationIsDirectory;
    BOOL file = _selectedDestination && !_selectedDestinationIsDirectory;
    _routePrefix.text = folder ? [NSString stringWithFormat:@"Carpeta: %@", _selectedDestination.lastPathComponent]
        : file ? @"Archivo de destino autorizado" : @"Documents/Parches/";
    _routeField.placeholder = folder ? @"Nombre del archivo de destino" : @"Carpeta/archivo.dat";
    _routeField.enabled = !file;
    _pasteButton.hidden = file;
    _localRouteButton.hidden = _selectedDestination == nil;
}
- (void)fillFolderFileNameIfPossible {
    if (!_selectedDestination || !_selectedDestinationIsDirectory || _routeField.text.length) return;
    NSString *onName = _profile[@"onName"];
    NSString *offName = _profile[@"offName"];
    if ([self validTargetFileName:onName] && [onName isEqualToString:offName]) _routeField.text = onName;
}
- (BOOL)routeReady {
    if (_selectedDestination) return !_selectedDestinationIsDirectory || [self validTargetFileName:_routeField.text];
    return [self normalizedRoute:_routeField.text] != nil;
}
- (void)updateCreateButton {
    _createButton.enabled = !_migrationBlocked && [self ready:YES] && [self ready:NO] && [self routeReady];
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Control de archivos";
    self.view.backgroundColor = UIColor.blackColor;
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    _profile = [[NSUserDefaults.standardUserDefaults dictionaryForKey:kProfile] mutableCopy] ?: [NSMutableDictionary new];
    _patches = [NSMutableArray new];
    for (id record in [NSUserDefaults.standardUserDefaults arrayForKey:kPatchList]) {
        if ([record isKindOfClass:NSDictionary.class]) [_patches addObject:[record mutableCopy]];
    }
    [self migrateLegacy];

    UIColor *red = [UIColor colorWithRed:0.72 green:0.04 blue:0.1 alpha:1];
    UIView *on = [self fileCard:YES];
    UIView *off = [self fileCard:NO];
    _nameField = [self field:@"Nombre del patch"];
    _routeField = [self field:@"Carpeta/archivo.dat"];
    _nameField.text = _profile[@"draftName"] ?: @"";
    _routeField.text = _profile[@"draftRoute"] ?: @"";
    [_nameField addTarget:self action:@selector(draftChanged) forControlEvents:UIControlEventEditingChanged];
    [_routeField addTarget:self action:@selector(manualRouteChanged) forControlEvents:UIControlEventEditingChanged];
    _pasteButton = [self button:@"Pegar" color:[UIColor colorWithWhite:0.19 alpha:1] icon:@"clipboard"];
    [_pasteButton addTarget:self action:@selector(pasteRoute) forControlEvents:UIControlEventTouchUpInside];
    [_pasteButton setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [_pasteButton setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    UIStackView *routeRow = [[UIStackView alloc] initWithArrangedSubviews:@[_routeField, _pasteButton]];
    routeRow.axis = UILayoutConstraintAxisHorizontal;
    routeRow.spacing = 8;
    _routePrefix = [self label:@"Documents/Parches/" size:13 color:UIColor.lightGrayColor];
    UIButton *chooseRoute = [self button:@"Seleccionar ruta" color:red icon:@"folder.badge.plus"];
    [chooseRoute addTarget:self action:@selector(selectRoute) forControlEvents:UIControlEventTouchUpInside];
    UIButton *chooseFile = [self button:@"Seleccionar archivo de destino" color:[UIColor colorWithWhite:0.19 alpha:1] icon:@"doc"];
    [chooseFile addTarget:self action:@selector(selectDestinationFile) forControlEvents:UIControlEventTouchUpInside];
    _localRouteButton = [self button:@"Usar ruta local" color:[UIColor colorWithWhite:0.19 alpha:1] icon:@"folder"];
    [_localRouteButton addTarget:self action:@selector(useLocalRoute) forControlEvents:UIControlEventTouchUpInside];
    _localRouteButton.hidden = YES;
    UIStackView *routeBody = [[UIStackView alloc] initWithArrangedSubviews:@[_routePrefix, routeRow, chooseRoute, chooseFile, _localRouteButton]];
    routeBody.axis = UILayoutConstraintAxisVertical;
    routeBody.spacing = 7;
    _createButton = [self button:@"Crear patch" color:red icon:@"plus"];
    [_createButton addTarget:self action:@selector(createPatch) forControlEvents:UIControlEventTouchUpInside];
    _formStack = [[UIStackView alloc] initWithArrangedSubviews:@[on, off, [self card:@"NOMBRE" body:_nameField], [self card:@"RUTA DEL PATCH" body:routeBody], _createButton]];
    _formStack.axis = UILayoutConstraintAxisVertical;
    _formStack.spacing = 12;
    UIButton *openPatches = [self button:@"Mis patches" color:[UIColor colorWithWhite:0.16 alpha:1] icon:@"folder"];
    [openPatches addTarget:self action:@selector(showPatches) forControlEvents:UIControlEventTouchUpInside];
    _status = [self label:@"" size:14 color:UIColor.lightGrayColor];
    _status.textAlignment = NSTextAlignmentCenter;
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[_formStack, openPatches, _status]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 14;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    UIScrollView *scroll = [UIScrollView new];
    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:scroll];
    [scroll addSubview:stack];
    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:safe.topAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:self.view.keyboardLayoutGuide.topAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor],
        [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:20],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-24],
        [stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:16],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-16],
        [stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-32]
    ]];
    [self refresh:_migrationBlocked ? @"No se pudo trasladar el patch anterior. Sus archivos se conservaron." : nil];
}
- (void)manualRouteChanged {
    [self draftChanged];
}
- (void)draftChanged {
    _profile[@"draftName"] = _nameField.text ?: @"";
    // The authorization is saved only when the patch is created. Never restore
    // a previously picked absolute path as an editable, unapproved local path.
    _profile[@"draftRoute"] = _selectedDestination ? @"" : (_routeField.text ?: @"");
    [self save];
    [self updateCreateButton];
}
- (void)pickDestinationType:(UTType *)type {
    if (_migrationBlocked || self.presentedViewController) return;
    [self.view endEditing:YES];
    // Native Files picker: only folders/documents explicitly exposed by iOS.
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc]
        initForOpeningContentTypes:@[type] asCopy:NO];
    if (_selectedDestination && _selectedDestinationIsDirectory) picker.directoryURL = _selectedDestination;
    picker.delegate = self;
    picker.allowsMultipleSelection = NO;
    _importSlot = 0;
    [self presentViewController:picker animated:YES completion:nil];
}
- (void)selectRoute {
    [self pickDestinationType:UTTypeFolder];
}
- (void)selectDestinationFile {
    [self pickDestinationType:UTTypeData];
}
- (void)useLocalRoute {
    _selectedDestination = nil;
    _selectedDestinationIsDirectory = NO;
    _routeField.text = @"";
    [self updateRouteControls];
    [self draftChanged];
    [self refresh:nil];
}
- (void)pasteRoute {
    if (_selectedDestination && !_selectedDestinationIsDirectory) return;
    NSString *value = UIPasteboard.generalPasteboard.string;
    if (value.length) _routeField.text = value;
    [self draftChanged];
}
- (void)showPatches {
    [self.view endEditing:YES];
    if (_patchListController || self.presentedViewController) return;
    UIViewController *controller = [UIViewController new];
    controller.title = @"Mis patches";
    controller.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    controller.view.backgroundColor = UIColor.blackColor;
    controller.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Volver" style:UIBarButtonItemStylePlain target:self action:@selector(closePatches)];
    _patchListController = controller;

    _listStack = [[UIStackView alloc] init];
    _listStack.axis = UILayoutConstraintAxisVertical;
    _listStack.spacing = 12;
    _listStatus = [self label:@"" size:14 color:UIColor.lightGrayColor];
    _listStatus.textAlignment = NSTextAlignmentCenter;
    _listStatus.hidden = YES;
    UIStackView *content = [[UIStackView alloc] initWithArrangedSubviews:@[_listStack, _listStatus]];
    content.axis = UILayoutConstraintAxisVertical;
    content.spacing = 14;
    content.translatesAutoresizingMaskIntoConstraints = NO;
    UIScrollView *scroll = [UIScrollView new];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    [controller.view addSubview:scroll];
    [scroll addSubview:content];
    UILayoutGuide *safe = controller.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:safe.topAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor],
        [content.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:20],
        [content.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-24],
        [content.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:16],
        [content.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-16],
        [content.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-32]
    ]];
    [self rebuildList];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:controller];
    nav.modalPresentationStyle = UIModalPresentationFullScreen;
    nav.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    nav.navigationBar.tintColor = UIColor.whiteColor;
    [self presentViewController:nav animated:YES completion:nil];
}
- (void)closePatches {
    if (!_patchListController) return;
    __weak typeof(self) weakSelf = self;
    [_patchListController dismissViewControllerAnimated:YES completion:^{
        typeof(self) owner = weakSelf;
        if (!owner) return;
        owner->_patchListController = nil;
        owner->_listStack = nil;
        owner->_listStatus = nil;
    }];
}
- (void)refresh:(NSString *)message {
    for (NSNumber *slot in @[@YES, @NO]) {
        BOOL on = slot.boolValue;
        BOOL ready = [self ready:on];
        UIButton *file = on ? _onButton : _offButton;
        UIButton *menu = on ? _onMenu : _offMenu;
        [self setTitle:ready ? _profile[[self nameKey:on]] : @"Importar archivo" onButton:file image:ready ? @"doc.fill" : @"plus"];
        file.enabled = !_migrationBlocked;
        menu.enabled = !_migrationBlocked;
        __weak typeof(self) weakSelf = self;
        UIAction *replace = [UIAction actionWithTitle:ready ? @"Reemplazar" : @"Importar" image:[UIImage systemImageNamed:@"arrow.triangle.2.circlepath"] identifier:nil handler:^(__unused UIAction *action) {
            [weakSelf importSlot:on ? 1 : 2];
        }];
        UIAction *remove = [UIAction actionWithTitle:@"Eliminar archivo" image:[UIImage systemImageNamed:@"trash"] identifier:nil handler:^(__unused UIAction *action) {
            [weakSelf removeSource:on];
        }];
        remove.attributes = ready ? UIMenuElementAttributesDestructive : (UIMenuElementAttributesDestructive | UIMenuElementAttributesDisabled);
        menu.menu = [UIMenu menuWithTitle:@"" children:@[replace, remove]];
        menu.showsMenuAsPrimaryAction = YES;
    }
    [self updateCreateButton];
    _status.text = message ?: @"";
    _status.hidden = _status.text.length == 0;
    _listStatus.text = message ?: @"";
    _listStatus.hidden = _listStatus.text.length == 0;
    [self rebuildList];
}
- (void)importOn { [self importSlot:1]; }
- (void)importOff { [self importSlot:2]; }
- (void)importSlot:(NSInteger)slot {
    if (_migrationBlocked) return;
    _importSlot = slot;
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[UTTypeData] asCopy:YES];
    picker.delegate = self;
    picker.allowsMultipleSelection = NO;
    [self presentViewController:picker animated:YES completion:nil];
}
- (void)documentPicker:(__unused UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject;
    if (!url || _migrationBlocked) return;
    if (_importSlot == 0) {
        BOOL accessed = [url startAccessingSecurityScopedResource];
        if (!accessed) { [self refresh:@"iOS no concedió acceso al destino seleccionado."]; return; }
        NSDictionary *attrs = [NSFileManager.defaultManager attributesOfItemAtPath:url.path error:nil];
        BOOL isDirectory = [attrs[NSFileType] isEqual:NSFileTypeDirectory];
        BOOL isFile = [attrs[NSFileType] isEqual:NSFileTypeRegular];
        [url stopAccessingSecurityScopedResource];
        if (!url.isFileURL || !url.lastPathComponent.length || (!isDirectory && !isFile)) {
            [self refresh:@"No se pudo seleccionar el destino."]; return;
        }
        _selectedDestination = url;
        _selectedDestinationIsDirectory = isDirectory;
        _routeField.text = isDirectory ? @"" : url.lastPathComponent;
        [self fillFolderFileNameIfPossible];
        [self updateRouteControls];
        [self draftChanged];
        [self refresh:isDirectory ? @"Carpeta seleccionada. Indica el nombre del archivo que se reemplazará." : @"Archivo de destino seleccionado."];
        return;
    }
    if (![self ensureStorage]) { [self refresh:@"No se pudo abrir el almacenamiento local."]; return; }
    BOOL on = _importSlot == 1;
    BOOL accessed = [url startAccessingSecurityScopedResource];
    NSData *data = [self readRegular:url.path];
    if (accessed) [url stopAccessingSecurityScopedResource];
    if (!data || ![data writeToFile:[self source:on] options:NSDataWritingAtomic error:nil]) {
        [self refresh:@"No se pudo importar. Selecciona un archivo de hasta 128 MB."];
        return;
    }
    _profile[[self nameKey:on]] = url.lastPathComponent;
    [self fillFolderFileNameIfPossible];
    [self draftChanged];
    [self refresh:@"Archivo importado."];
}
- (void)removeSource:(BOOL)on {
    if (_migrationBlocked) return;
    if ([self ready:on] && ![NSFileManager.defaultManager removeItemAtPath:[self source:on] error:nil]) {
        [self refresh:@"No se pudo eliminar el archivo."]; return;
    }
    [_profile removeObjectForKey:[self nameKey:on]];
    [self save];
    [self refresh:nil];
}
- (void)createPatch {
    [self.view endEditing:YES];
    if (_migrationBlocked || ![self ready:YES] || ![self ready:NO]) return;
    NSString *route = nil;
    NSData *bookmark = nil;
    NSString *fileName = _selectedDestinationIsDirectory ? _routeField.text : nil;
    if (_selectedDestination) {
        BOOL accessed = [_selectedDestination startAccessingSecurityScopedResource];
        if (!accessed) { [self refresh:@"iOS no concedió acceso al destino seleccionado."]; return; }
        route = [self authorizedTarget:_selectedDestination directory:_selectedDestinationIsDirectory fileName:fileName];
        if (route) bookmark = [_selectedDestination bookmarkDataWithOptions:0 includingResourceValuesForKeys:nil relativeToURL:nil error:nil];
        [_selectedDestination stopAccessingSecurityScopedResource];
        if (!route) { [self refresh:@"El destino debe ser un archivo existente y autorizado de hasta 128 MB."]; return; }
        if (!bookmark.length) { [self refresh:@"No se pudo conservar el permiso del destino."]; return; }
    } else {
        route = [self normalizedRoute:_routeField.text];
    }
    if (!route) { [self refresh:@"Escribe una ruta válida dentro de Documents/Parches o selecciona un destino autorizado."]; return; }
    for (NSDictionary *existing in _patches) {
        if ([existing[@"route"] caseInsensitiveCompare:route] == NSOrderedSame) {
            [self refresh:@"Ya existe un patch para ese destino."]; return;
        }
    }
    NSString *name = [_nameField.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (!name.length) name = route.lastPathComponent;
    if (name.length > 120) { [self refresh:@"El nombre es demasiado largo."]; return; }
    NSMutableDictionary *patch = [@{@"id": NSUUID.UUID.UUIDString, @"name": name, @"route": route,
        @"onName": _profile[@"onName"], @"offName": _profile[@"offName"],
        @"applied": @NO, @"active": @NO, @"originalExists": @NO} mutableCopy];
    if (bookmark) {
        patch[@"destinationBookmark"] = bookmark;
        patch[@"destinationIsDirectory"] = @(_selectedDestinationIsDirectory);
        if (_selectedDestinationIsDirectory) patch[@"destinationFileName"] = fileName;
    }
    if (![self copyDraftToPatch:patch includeBackup:NO]) {
        [self refresh:@"No se pudo guardar el patch."]; return;
    }
    [_patches addObject:patch];
    [self savePatches];
    _nameField.text = @"";
    _routeField.text = @"";
    _selectedDestination = nil;
    _selectedDestinationIsDirectory = NO;
    [self updateRouteControls];
    [self draftChanged];
    [self refresh:@"Patch creado y guardado."];
    [self showPatches];
}
- (BOOL)matchesCurrent:(NSString *)target patch:(NSDictionary *)patch {
    NSData *actual = [self readRegular:target];
    NSData *expected = [self readRegular:[self patchFile:patch name:[patch[@"active"] boolValue] ? @"on.dat" : @"off.dat"]];
    return actual && expected && [actual isEqualToData:expected];
}
- (void)applyPatch:(NSMutableDictionary *)patch {
    if (![_patches containsObject:patch]) return;
    BOOL already = [patch[@"applied"] boolValue];
    BOOL desired = ![patch[@"active"] boolValue];
    NSData *bookmark = patch[@"destinationBookmark"];
    BOOL securityAccess = NO;
    NSURL *destination = nil;
    NSString *target = nil;
    if ([bookmark isKindOfClass:NSData.class]) {
        BOOL stale = NO;
        destination = [NSURL URLByResolvingBookmarkData:bookmark options:0 relativeToURL:nil bookmarkDataIsStale:&stale error:nil];
        if (!destination || stale) {
            [self refresh:@"El permiso del destino ya no está disponible."];
            return;
        }
        securityAccess = [destination startAccessingSecurityScopedResource];
        if (!securityAccess) { [self refresh:@"iOS no concedió acceso al destino seleccionado."]; return; }
        target = [self authorizedTarget:destination directory:[patch[@"destinationIsDirectory"] boolValue]
                               fileName:patch[@"destinationFileName"]];
    } else {
        target = [self targetForRoute:patch[@"route"] createFolders:!already];
    }
    NSData *data = [self readRegular:[self patchFile:patch name:desired ? @"on.dat" : @"off.dat"]];
    if (!target || !data) {
        if (securityAccess) [destination stopAccessingSecurityScopedResource];
        [self refresh:@"El destino o los archivos no están disponibles."]; return;
    }
    BOOL originalExists = [patch[@"originalExists"] boolValue];
    if (already) {
        if (![self matchesCurrent:target patch:patch]) {
            if (securityAccess) [destination stopAccessingSecurityScopedResource];
            [self refresh:@"El destino cambió. No se reemplazó."]; return;
        }
    } else {
        NSError *error = nil;
        NSDictionary *attrs = [NSFileManager.defaultManager attributesOfItemAtPath:target error:&error];
        if (!attrs && !([error.domain isEqualToString:NSCocoaErrorDomain] &&
            (error.code == NSFileNoSuchFileError || error.code == NSFileReadNoSuchFileError))) {
            if (securityAccess) [destination stopAccessingSecurityScopedResource];
            [self refresh:@"No se pudo verificar el destino."]; return;
        }
        originalExists = attrs != nil;
        if (originalExists) {
            NSData *original = [self readRegular:target];
            if (!original || ![original writeToFile:[self patchFile:patch name:@"original.dat"] options:NSDataWritingAtomic error:nil]) {
                if (securityAccess) [destination stopAccessingSecurityScopedResource];
                [self refresh:@"No se pudo guardar la copia original."]; return;
            }
        }
    }
    BOOL wrote = [data writeToFile:target options:NSDataWritingAtomic error:nil];
    if (securityAccess) [destination stopAccessingSecurityScopedResource];
    if (!wrote) { [self refresh:@"No se pudo aplicar el patch."]; return; }
    patch[@"applied"] = @YES;
    patch[@"active"] = @(desired);
    patch[@"originalExists"] = @(originalExists);
    [self savePatches];
    [self refresh:nil];
}
- (BOOL)restorePatch:(NSMutableDictionary *)patch {
    if (![patch[@"applied"] boolValue]) return YES;
    NSData *bookmark = patch[@"destinationBookmark"];
    NSURL *destination = nil;
    BOOL securityAccess = NO;
    NSString *target = nil;
    if ([bookmark isKindOfClass:NSData.class]) {
        BOOL stale = NO;
        destination = [NSURL URLByResolvingBookmarkData:bookmark options:0 relativeToURL:nil bookmarkDataIsStale:&stale error:nil];
        if (!destination || stale) {
            [self refresh:@"No se pudo recuperar el acceso al archivo original."]; return NO;
        }
        securityAccess = [destination startAccessingSecurityScopedResource];
        if (!securityAccess) { [self refresh:@"iOS no concedió acceso al archivo original."]; return NO; }
        target = [self authorizedTarget:destination directory:[patch[@"destinationIsDirectory"] boolValue]
                               fileName:patch[@"destinationFileName"]];
    } else {
        target = [self targetForRoute:patch[@"route"] createFolders:NO];
    }
    if (!target || ![self matchesCurrent:target patch:patch]) {
        if (securityAccess) [destination stopAccessingSecurityScopedResource];
        [self refresh:@"El destino cambió. No se modificó ni eliminó."]; return NO;
    }
    BOOL ok;
    if ([patch[@"originalExists"] boolValue]) {
        NSData *original = [self readRegular:[self patchFile:patch name:@"original.dat"]];
        ok = original && [original writeToFile:target options:NSDataWritingAtomic error:nil];
    } else {
        ok = [NSFileManager.defaultManager removeItemAtPath:target error:nil];
    }
    if (securityAccess) [destination stopAccessingSecurityScopedResource];
    if (!ok) { [self refresh:@"No se pudo restaurar el original."]; return NO; }
    patch[@"applied"] = @NO;
    patch[@"active"] = @NO;
    patch[@"originalExists"] = @NO;
    [self savePatches];
    [self refresh:@"Original restaurado. El patch sigue guardado."];
    return YES;
}
- (void)confirmDelete:(NSMutableDictionary *)patch {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Eliminar patch" message:@"Si se había utilizado, se restaurará primero el destino. Los otros patches no cambiarán." preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"Eliminar" style:UIAlertActionStyleDestructive handler:^(__unused UIAlertAction *action) {
        [weakSelf deletePatch:patch];
    }]];
    UIViewController *presenter = _patchListController ?: self;
    [presenter presentViewController:alert animated:YES completion:nil];
}
- (void)deletePatch:(NSMutableDictionary *)patch {
    if (![_patches containsObject:patch] || ![self restorePatch:patch]) return;
    NSString *directory = [self patchDirectory:patch];
    if (!directory || ![NSFileManager.defaultManager removeItemAtPath:directory error:nil]) {
        [self refresh:@"No se pudo eliminar el patch."]; return;
    }
    [_patches removeObject:patch];
    [self savePatches];
    [self refresh:@"Patch eliminado."];
}
- (void)rebuildList {
    if (!_listStack) return;
    for (UIView *v in [_listStack.arrangedSubviews copy]) {
        [_listStack removeArrangedSubview:v];
        [v removeFromSuperview];
    }
    if (!_patches.count) {
        [_listStack addArrangedSubview:[self label:@"Todavía no tienes patches guardados." size:14 color:UIColor.lightGrayColor]];
        return;
    }
    for (NSMutableDictionary *patch in [_patches reverseObjectEnumerator]) {
        BOOL active = [patch[@"active"] boolValue];
        UILabel *name = [self label:patch[@"name"] size:17 color:UIColor.whiteColor];
        UISwitch *toggle = [UISwitch new];
        toggle.onTintColor = UIColor.systemGreenColor;
        toggle.on = active;
        toggle.accessibilityLabel = [NSString stringWithFormat:@"Activar o apagar %@", patch[@"name"]];
        [toggle setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
        [toggle setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
        __weak typeof(self) weakSelf = self;
        [toggle addAction:[UIAction actionWithHandler:^(__unused UIAction *action) {
            [weakSelf applyPatch:patch];
        }] forControlEvents:UIControlEventValueChanged];
        UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[name, toggle]];
        row.axis = UILayoutConstraintAxisHorizontal;
        row.alignment = UIStackViewAlignmentCenter;
        row.spacing = 12;
        row.layoutMargins = UIEdgeInsetsMake(15, 16, 15, 16);
        row.layoutMarginsRelativeArrangement = YES;
        row.backgroundColor = [UIColor colorWithWhite:0.105 alpha:1];
        row.layer.cornerRadius = 14;
        [row.heightAnchor constraintGreaterThanOrEqualToConstant:62].active = YES;
        // Recovery remains available by holding the row, without placing extra
        // controls in the normal name-and-switch list.
        UILongPressGestureRecognizer *hold = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(patchRecoveryHeld:)];
        row.tag = (NSInteger)[_patches indexOfObjectIdenticalTo:patch];
        [row addGestureRecognizer:hold];
        [_listStack addArrangedSubview:row];
    }
}
- (void)patchRecoveryHeld:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state != UIGestureRecognizerStateBegan) return;
    NSInteger index = gesture.view.tag;
    if (index < 0 || (NSUInteger)index >= _patches.count) return;
    NSMutableDictionary *patch = _patches[(NSUInteger)index];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:patch[@"name"] message:@"Eliminar el patch restaura primero el destino original, si se había utilizado." preferredStyle:UIAlertControllerStyleAlert];
    __weak typeof(self) weakSelf = self;
    if ([patch[@"applied"] boolValue]) {
        [alert addAction:[UIAlertAction actionWithTitle:@"Restaurar original" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action) {
            [weakSelf restorePatch:patch];
        }]];
    }
    [alert addAction:[UIAlertAction actionWithTitle:@"Eliminar patch" style:UIAlertActionStyleDestructive handler:^(__unused UIAlertAction *action) {
        [weakSelf deletePatch:patch];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [_patchListController presentViewController:alert animated:YES completion:nil];
}
@end
