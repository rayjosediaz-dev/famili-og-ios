// Local file profiles. All generated paths stay in this app's Documents/Parches.
// No WQAccess or cross-container file operations are used here.
#import <UIKit/UIKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

@interface WQPantherFilesViewController : UIViewController <UIDocumentPickerDelegate>
@end

@implementation WQPantherFilesViewController {
    UILabel *_status;
    UILabel *_routeLabel;
    UIButton *_onButton;
    UIButton *_offButton;
    UIButton *_onMenu;
    UIButton *_offMenu;
    UIButton *_createButton;
    UIButton *_restoreButton;
    UISwitch *_switch;
    NSInteger _importSlot;
    NSMutableDictionary *_profile;
}

static NSString *const kProfile = @"PantherLocalPatch.v2";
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
- (NSString *)backup {
    return [[self storage] stringByAppendingPathComponent:@"original.dat"];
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
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Control de archivos";
    self.view.backgroundColor = UIColor.blackColor;
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    NSDictionary *saved = [NSUserDefaults.standardUserDefaults dictionaryForKey:kProfile];
    _profile = [saved mutableCopy] ?: [NSMutableDictionary new];
    UIColor *red = [UIColor colorWithRed:0.72 green:0.04 blue:0.1 alpha:1];
    UILabel *heading = [self label:@"ARCHIVOS DE ACTIVACIÓN" size:20 color:UIColor.whiteColor];
    heading.textAlignment = NSTextAlignmentCenter;
    UIView *on = [self fileCard:YES];
    UIView *off = [self fileCard:NO];
    _routeLabel = [self label:@"" size:14 color:UIColor.whiteColor];
    UIView *route = [self card:@"RUTA DEL PATCH" body:_routeLabel];
    _createButton = [self button:@"Crear patch" color:red icon:@"plus"];
    [_createButton addTarget:self action:@selector(createPatch) forControlEvents:UIControlEventTouchUpInside];
    _restoreButton = [self button:@"Restaurar original y quitar patch" color:[UIColor colorWithWhite:0.16 alpha:1] icon:@"arrow.uturn.backward"];
    [_restoreButton addTarget:self action:@selector(confirmRestore) forControlEvents:UIControlEventTouchUpInside];
    _switch = [UISwitch new];
    _switch.onTintColor = UIColor.systemGreenColor;
    [_switch addTarget:self action:@selector(toggleChanged:) forControlEvents:UIControlEventValueChanged];
    UILabel *switchLabel = [self label:@"Encender / Apagar" size:17 color:UIColor.whiteColor];
    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[switchLabel, _switch]];
    row.axis = UILayoutConstraintAxisHorizontal;
    row.alignment = UIStackViewAlignmentCenter;
    row.distribution = UIStackViewDistributionEqualSpacing;
    _status = [self label:@"" size:14 color:UIColor.lightGrayColor];
    _status.textAlignment = NSTextAlignmentCenter;
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[heading, on, off, route, _createButton, [self card:@"ESTADO" body:row], _status, _restoreButton]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 15;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    UIScrollView *scroll = [UIScrollView new];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:scroll];
    [scroll addSubview:stack];
    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:safe.topAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor],
        [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:24],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-24],
        [stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:20],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-20],
        [stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-40]
    ]];
    [self refresh:nil];
}
- (void)refresh:(NSString *)message {
    BOOL configured = [_profile[@"route"] isKindOfClass:NSString.class];
    BOOL active = [_profile[@"active"] boolValue];
    for (NSNumber *slot in @[@YES, @NO]) {
        BOOL on = slot.boolValue;
        BOOL ready = [self ready:on];
        UIButton *file = on ? _onButton : _offButton;
        UIButton *menu = on ? _onMenu : _offMenu;
        NSString *name = ready ? _profile[[self nameKey:on]] : @"Importar archivo";
        [self setTitle:name onButton:file image:ready ? @"doc.fill" : @"plus"];
        file.enabled = !configured;
        menu.enabled = !configured;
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
    _routeLabel.text = configured ? [NSString stringWithFormat:@"Documents/Parches/%@", _profile[@"route"]] : @"Sin ruta seleccionada";
    _createButton.enabled = !configured && [self ready:YES] && [self ready:NO];
    _restoreButton.hidden = !configured;
    _switch.enabled = configured && [self ready:YES] && [self ready:NO];
    [_switch setOn:active animated:NO];
    _status.textColor = active ? UIColor.systemGreenColor : UIColor.lightGrayColor;
    _status.text = message ?: (configured ? (active ? @"● ENCENDIDO" : @"● APAGADO") : @"Importa los dos archivos para crear un patch.");
}
- (void)importOn { [self importSlot:1]; }
- (void)importOff { [self importSlot:2]; }
- (void)importSlot:(NSInteger)slot {
    if (_profile[@"route"]) return;
    _importSlot = slot;
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[UTTypeData] asCopy:YES];
    picker.delegate = self;
    picker.allowsMultipleSelection = NO;
    [self presentViewController:picker animated:YES completion:nil];
}
- (void)documentPicker:(__unused UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject;
    if (!url || _profile[@"route"]) return;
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
    [self save];
    [self refresh:@"Archivo importado correctamente."];
}
- (void)removeSource:(BOOL)on {
    if (_profile[@"route"]) return;
    if ([self ready:on] && ![NSFileManager.defaultManager removeItemAtPath:[self source:on] error:nil]) {
        [self refresh:@"No se pudo eliminar el archivo."]; return;
    }
    [_profile removeObjectForKey:[self nameKey:on]];
    [self save];
    [self refresh:nil];
}
- (void)createPatch {
    if (_profile[@"route"] || ![self ready:YES] || ![self ready:NO]) return;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Crear patch" message:@"Escribe la carpeta y el nombre del archivo dentro de Documents/Parches. Si ya existe, se guardará una copia antes de reemplazarlo." preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.placeholder = @"MisArchivos/configuracion.json";
        field.text = [@"MisArchivos/" stringByAppendingString:self->_profile[@"offName"] ?: @"configuracion.json"];
        field.autocapitalizationType = UITextAutocapitalizationTypeNone;
        field.autocorrectionType = UITextAutocorrectionTypeNo;
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    __weak UIAlertController *weakAlert = alert;
    [alert addAction:[UIAlertAction actionWithTitle:@"Guardar patch" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action) {
        NSString *route = [weakAlert.textFields.firstObject.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        [weakSelf preparePatch:route];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)preparePatch:(NSString *)route {
    if (_profile[@"route"]) return;
    if (![self ensureStorage]) { [self refresh:@"No se pudo abrir el almacenamiento local."]; return; }
    NSString *target = [self targetForRoute:route createFolders:YES];
    NSData *off = [self readRegular:[self source:NO]];
    if (!target || !off || ![self ready:YES]) { [self refresh:@"Ruta o archivos no válidos."]; return; }
    NSFileManager *fm = NSFileManager.defaultManager;
    NSError *attributeError = nil;
    NSDictionary *attrs = [fm attributesOfItemAtPath:target error:&attributeError];
    if (!attrs && !([attributeError.domain isEqualToString:NSCocoaErrorDomain] &&
        (attributeError.code == NSFileNoSuchFileError || attributeError.code == NSFileReadNoSuchFileError))) {
        [self refresh:@"No se pudo verificar el destino."]; return;
    }
    BOOL originalExists = attrs != nil;
    if (originalExists) {
        NSData *original = [self readRegular:target];
        if (!original || ![original writeToFile:self.backup options:NSDataWritingAtomic error:nil]) {
            [self refresh:@"No se pudo respaldar el archivo original."]; return;
        }
    }
    if (![off writeToFile:target options:NSDataWritingAtomic error:nil]) {
        [self refresh:@"No se pudo escribir el patch."]; return;
    }
    _profile[@"route"] = route;
    _profile[@"originalExists"] = @(originalExists);
    _profile[@"active"] = @NO;
    [self save];
    [self refresh:@"Patch guardado. Puedes encenderlo o apagarlo."];
}
- (BOOL)matchesCurrent:(NSString *)target {
    NSData *current = [self readRegular:target];
    NSData *expected = [self readRegular:[self source:[_profile[@"active"] boolValue]]];
    return current && expected && [current isEqualToData:expected];
}
- (void)toggleChanged:(UISwitch *)sender {
    BOOL desired = sender.on;
    NSString *target = [self targetForRoute:_profile[@"route"] createFolders:NO];
    NSData *data = [self readRegular:[self source:desired]];
    if (!target || !data || ![self matchesCurrent:target]) {
        [self refresh:@"El destino cambió o no está disponible. No se reemplazó."]; return;
    }
    if (![data writeToFile:target options:NSDataWritingAtomic error:nil]) {
        [self refresh:@"No se pudo aplicar el archivo."]; return;
    }
    _profile[@"active"] = @(desired);
    [self save];
    [self refresh:desired ? @"● ENCENDIDO · Archivo aplicado" : @"● APAGADO · Archivo aplicado"];
}
- (void)confirmRestore {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Quitar patch" message:@"Se restaurará la copia original. Si el archivo fue creado por el patch, se retirará únicamente ese archivo." preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"Restaurar" style:UIAlertActionStyleDestructive handler:^(__unused UIAlertAction *action) { [weakSelf restore]; }]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)restore {
    NSString *target = [self targetForRoute:_profile[@"route"] createFolders:NO];
    if (!target || ![self matchesCurrent:target]) { [self refresh:@"El destino cambió. No se eliminó ni reemplazó."]; return; }
    BOOL ok;
    if ([_profile[@"originalExists"] boolValue]) {
        NSData *original = [self readRegular:self.backup];
        ok = original && [original writeToFile:target options:NSDataWritingAtomic error:nil];
    } else {
        ok = [NSFileManager.defaultManager removeItemAtPath:target error:nil];
    }
    if (!ok) { [self refresh:@"No se pudo restaurar el original."]; return; }
    [_profile removeObjectsForKeys:@[@"route", @"originalExists", @"active"]];
    [self save];
    [self refresh:@"Patch retirado. Archivos importados conservados."];
}
@end
