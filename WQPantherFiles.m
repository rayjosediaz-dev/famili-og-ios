// Panther file switch: imports two local files and copies the selected file
// to a user-chosen destination inside this app's Documents directory.
// This feature never writes to another app.
#import <UIKit/UIKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

@interface WQPantherFilesViewController : UIViewController <UIDocumentPickerDelegate, UITextFieldDelegate>
@end

@implementation WQPantherFilesViewController {
    UILabel *_status;
    UIButton *_onFileButton;
    UIButton *_offFileButton;
    UITextField *_destination;
    UITextField *_profileName;
    UIButton *_browseButton;
    UISwitch *_switch;
    UIButton *_configurationButton;
    UIStackView *_mainStack;
    UIStackView *_configurationStack;
    BOOL _collapsed;
    NSInteger _importSlot;
    BOOL _active;
}
static NSString *const kPantherFilesFolder = @"PantherSwitch";
static NSString *const kPantherFileDestination = @"PantherSwitch.destination";
static NSString *const kPantherFileActive = @"PantherSwitch.active";
static NSString *const kPantherFilesCollapsed = @"PantherSwitch.collapsed";
static NSString *const kPantherFilesName = @"PantherSwitch.name";
- (NSString *)storage { return [NSHomeDirectory() stringByAppendingPathComponent:[@"Documents" stringByAppendingPathComponent:kPantherFilesFolder]]; }
- (NSString *)storedFile:(BOOL)on { return [[self storage] stringByAppendingPathComponent:(on ? @"encender.dat" : @"apagar.dat")]; }
- (NSString *)documents {
    return [[NSHomeDirectory() stringByAppendingPathComponent:@"Documents"] stringByResolvingSymlinksInPath];
}
- (BOOL)isLocalDirectory:(NSString *)path {
    NSString *root = self.documents;
    NSString *canonical = [path stringByResolvingSymlinksInPath];
    if (![canonical isEqualToString:path]) return NO;
    if (![path isEqualToString:root] && ![path hasPrefix:[root stringByAppendingString:@"/"]]) return NO;
    NSString *reserved = [root stringByAppendingPathComponent:kPantherFilesFolder];
    if ([path isEqualToString:reserved] || [path hasPrefix:[reserved stringByAppendingString:@"/"]]) return NO;
    BOOL directory = NO;
    return [NSFileManager.defaultManager fileExistsAtPath:path isDirectory:&directory] && directory;
}
- (NSString *)safeDestination {
    NSString *name = [_destination.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (!name.length || [name hasPrefix:@"/"]) return nil;
    for (NSString *part in [name componentsSeparatedByString:@"/"]) {
        if (!part.length || [part isEqualToString:@"."] || [part isEqualToString:@".."]) return nil;
    }
    NSString *target = [self.documents stringByAppendingPathComponent:name];
    if (![self isLocalDirectory:target.stringByDeletingLastPathComponent]) return nil;
    NSDictionary *attrs = [NSFileManager.defaultManager attributesOfItemAtPath:target error:NULL];
    if (attrs && ![attrs[NSFileType] isEqualToString:NSFileTypeRegular]) return nil;
    if (![[target stringByResolvingSymlinksInPath] isEqualToString:target]) return nil;
    return target;
}
- (void)browseDestination {
    [self.view endEditing:YES];
    [self browseFolder:self.documents];
}
- (void)browseFolder:(NSString *)folder {
    if (![self isLocalDirectory:folder]) return;
    NSString *root = self.documents;
    NSString *relative = [folder isEqualToString:root] ? @"" : [folder substringFromIndex:root.length + 1];
    NSString *title = relative.length ? [@"Documents/" stringByAppendingString:relative] : @"Documents";
    UIAlertController *menu = [UIAlertController alertControllerWithTitle:title message:@"Elige una carpeta de esta app." preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    [menu addAction:[UIAlertAction actionWithTitle:@"Elegir esta carpeta" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action) {
        WQPantherFilesViewController *strongSelf = weakSelf;
        if (!strongSelf) return;
        [strongSelf promptFilenameInFolder:relative];
    }]];
    if (relative.length) {
        [menu addAction:[UIAlertAction actionWithTitle:@"Volver a la carpeta anterior" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action) {
            [weakSelf browseFolder:folder.stringByDeletingLastPathComponent];
        }]];
    }
    NSArray<NSString *> *names = [[NSFileManager.defaultManager contentsOfDirectoryAtPath:folder error:NULL] sortedArrayUsingSelector:@selector(localizedStandardCompare:)];
    for (NSString *name in names) {
        if ([name hasPrefix:@"."]) continue;
        NSString *child = [folder stringByAppendingPathComponent:name];
        if (![self isLocalDirectory:child]) continue;
        [menu addAction:[UIAlertAction actionWithTitle:[@"📁 " stringByAppendingString:name] style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action) {
            [weakSelf browseFolder:child];
        }]];
    }
    [menu addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    menu.popoverPresentationController.sourceView = _browseButton;
    menu.popoverPresentationController.sourceRect = _browseButton.bounds;
    [self presentViewController:menu animated:YES completion:nil];
}
- (void)promptFilenameInFolder:(NSString *)relative {
    UIAlertController *prompt = [UIAlertController alertControllerWithTitle:@"Nombre del archivo" message:@"Indica el nombre de destino." preferredStyle:UIAlertControllerStyleAlert];
    [prompt addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.placeholder = @"configuracion.json";
        field.autocapitalizationType = UITextAutocapitalizationTypeNone;
        field.autocorrectionType = UITextAutocorrectionTypeNo;
    }];
    __weak typeof(self) weakSelf = self;
    __weak UIAlertController *weakPrompt = prompt;
    [prompt addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [prompt addAction:[UIAlertAction actionWithTitle:@"Usar destino" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action) {
        WQPantherFilesViewController *strongSelf = weakSelf;
        if (!strongSelf) return;
        NSString *name = [weakPrompt.textFields.firstObject.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if (!name.length || [name containsString:@"/"] || [name isEqualToString:@"."] || [name isEqualToString:@".."]) {
            [strongSelf updateStatus:@"Nombre de archivo no válido."];
            return;
        }
        strongSelf->_destination.text = relative.length ? [relative stringByAppendingPathComponent:name] : name;
        [strongSelf updateStatus:@"Destino seleccionado. Aplica con el interruptor."];
    }]];
    [self presentViewController:prompt animated:YES completion:nil];
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Control de archivos";
    self.view.backgroundColor = UIColor.blackColor;
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    UIColor *red = [UIColor colorWithRed:0.72 green:0.04 blue:0.1 alpha:1];
    _status = [UILabel new];
    _status.textColor = UIColor.whiteColor;
    _status.textAlignment = NSTextAlignmentCenter;
    _status.numberOfLines = 0;
    _status.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    _onFileButton = [UIButton buttonWithType:UIButtonTypeSystem];
    _offFileButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [_onFileButton setTitle:@"＋  Importar archivo de encendido" forState:UIControlStateNormal];
    [_offFileButton setTitle:@"＋  Importar archivo de apagado" forState:UIControlStateNormal];
    [_onFileButton addTarget:self action:@selector(importOn) forControlEvents:UIControlEventTouchUpInside];
    [_offFileButton addTarget:self action:@selector(importOff) forControlEvents:UIControlEventTouchUpInside];
    UILabel *nameTitle = [UILabel new];
    nameTitle.text = @"Nombre personalizado";
    nameTitle.textColor = UIColor.lightGrayColor;
    nameTitle.font = [UIFont systemFontOfSize:13];
    _profileName = [UITextField new];
    _profileName.placeholder = @"Escribe un nombre";
    _profileName.text = [NSUserDefaults.standardUserDefaults stringForKey:kPantherFilesName] ?: @"";
    _profileName.textColor = UIColor.whiteColor;
    _profileName.borderStyle = UITextBorderStyleRoundedRect;
    _profileName.backgroundColor = [UIColor colorWithWhite:0.14 alpha:1];
    _profileName.delegate = self;
    [_profileName addTarget:self action:@selector(updateProfileName) forControlEvents:UIControlEventEditingChanged];
    [_profileName.heightAnchor constraintEqualToConstant:48].active = YES;
    _destination = [UITextField new];
    _destination.placeholder = @"Ejemplo: ajustes/configuracion.json";
    _destination.text = [NSUserDefaults.standardUserDefaults stringForKey:kPantherFileDestination] ?: @"";
    _destination.textColor = UIColor.whiteColor;
    _destination.autocapitalizationType = UITextAutocapitalizationTypeNone;
    _destination.autocorrectionType = UITextAutocorrectionTypeNo;
    _destination.borderStyle = UITextBorderStyleRoundedRect;
    _destination.backgroundColor = [UIColor colorWithWhite:0.14 alpha:1];
    _destination.delegate = self;
    UILabel *pathTitle = [UILabel new];
    pathTitle.text = @"Destino en Documents";
    _browseButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [_browseButton setTitle:@"📁  Elegir carpeta" forState:UIControlStateNormal];
    [_browseButton addTarget:self action:@selector(browseDestination) forControlEvents:UIControlEventTouchUpInside];
    _browseButton.tintColor = UIColor.whiteColor;
    _browseButton.backgroundColor = [UIColor colorWithWhite:0.18 alpha:1];
    _browseButton.layer.cornerRadius = 12;
    [_browseButton.heightAnchor constraintEqualToConstant:44].active = YES;
    pathTitle.textColor = UIColor.lightGrayColor;
    pathTitle.font = [UIFont systemFontOfSize:13];
    _switch = [UISwitch new];
    _switch.onTintColor = [UIColor colorWithRed:0.1 green:0.83 blue:0.3 alpha:1];
    [_switch addTarget:self action:@selector(toggleChanged:) forControlEvents:UIControlEventValueChanged];
    _configurationButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self updateProfileName];
    _configurationButton.titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [_configurationButton setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    _configurationButton.titleLabel.font = [UIFont boldSystemFontOfSize:17];
    _configurationButton.tintColor = UIColor.whiteColor;
    _configurationButton.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    [_configurationButton addTarget:self action:@selector(toggleConfiguration) forControlEvents:UIControlEventTouchUpInside];
    [_configurationButton.heightAnchor constraintGreaterThanOrEqualToConstant:44].active = YES;
    [_switch setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    _switch.accessibilityLabel = @"Encender o apagar archivo";
    UIStackView *switchRow = [[UIStackView alloc] initWithArrangedSubviews:@[_configurationButton, _switch]];
    switchRow.axis = UILayoutConstraintAxisHorizontal;
    switchRow.alignment = UIStackViewAlignmentCenter;
    switchRow.distribution = UIStackViewDistributionEqualSpacing;
    UILabel *help = [UILabel new];
    help.text = @"Los archivos se guardan en esta app. Al cambiar el interruptor, se copia el archivo correspondiente al destino indicado. No modifica otras apps.";
    help.numberOfLines = 0;
    help.textColor = UIColor.lightGrayColor;
    help.font = [UIFont systemFontOfSize:12];
    _configurationStack = [[UIStackView alloc] initWithArrangedSubviews:@[nameTitle, _profileName, _onFileButton, _offFileButton, pathTitle, _destination, _browseButton, _status, help]];
    _configurationStack.axis = UILayoutConstraintAxisVertical;
    _configurationStack.spacing = 16;
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[switchRow]];
    _mainStack = stack;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 16;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    UIScrollView *scroll = [UIScrollView new];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:scroll];
    [scroll addSubview:stack];
    for (UIButton *b in @[_onFileButton,_offFileButton]) {
        b.backgroundColor = red; b.tintColor = UIColor.whiteColor;
        b.layer.cornerRadius = 12;
        [b.heightAnchor constraintGreaterThanOrEqualToConstant:50].active = YES;
    }
    [_destination.heightAnchor constraintEqualToConstant:48].active = YES;
    [NSLayoutConstraint activateConstraints:@[
        [scroll.leadingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor],
        [scroll.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor],
        [stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:22],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-22],
        [stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-44],
        [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:28],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-24]
    ]];
    _active = [NSUserDefaults.standardUserDefaults boolForKey:kPantherFileActive];
    _switch.on = _active;
    [self updateStatus:nil];
    [self setConfigurationCollapsed:[NSUserDefaults.standardUserDefaults boolForKey:kPantherFilesCollapsed]];
}
- (void)updateProfileName {
    NSString *name = [_profileName.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    [_configurationButton setTitle:name.length ? name : @"Archivos de activación" forState:UIControlStateNormal];
    [NSUserDefaults.standardUserDefaults setObject:name ?: @"" forKey:kPantherFilesName];
}
- (void)setConfigurationCollapsed:(BOOL)collapsed {
    _collapsed = collapsed;
    if (collapsed) {
        [_mainStack removeArrangedSubview:_configurationStack];
        [_configurationStack removeFromSuperview];
    } else if (_configurationStack.superview != _mainStack) {
        [_mainStack addArrangedSubview:_configurationStack];
    }
    _configurationButton.accessibilityHint = collapsed ? @"Toca para mostrar la configuración" : @"Toca para plegar la configuración";
    _configurationButton.accessibilityValue = collapsed ? @"Configuración plegada" : @"Configuración visible";
    [NSUserDefaults.standardUserDefaults setBool:collapsed forKey:kPantherFilesCollapsed];
}
- (void)toggleConfiguration {
    [self.view endEditing:YES];
    if (!_collapsed && [self safeDestination]) {
        [NSUserDefaults.standardUserDefaults setObject:_destination.text forKey:kPantherFileDestination];
    }
    [self setConfigurationCollapsed:!_collapsed];
}
- (void)showSwitchError:(NSString *)message {
    [self updateStatus:message];
    if (!_collapsed) return;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"No se pudo aplicar el archivo" message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Aceptar" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)updateStatus:(NSString *)message {
    BOOL hasOn = [NSFileManager.defaultManager fileExistsAtPath:[self storedFile:YES]];
    BOOL hasOff = [NSFileManager.defaultManager fileExistsAtPath:[self storedFile:NO]];
    NSString *state = _active ? @"● ENCENDIDO" : @"● APAGADO";
    _status.text = message ?: [NSString stringWithFormat:@"%@\nEncender: %@  ·  Apagar: %@",state,hasOn?@"listo":@"sin archivo",hasOff?@"listo":@"sin archivo"];
    _status.textColor = _active ? UIColor.systemGreenColor : UIColor.whiteColor;
}
- (void)importOn { [self importSlot:1]; }
- (void)importOff { [self importSlot:2]; }
- (void)importSlot:(NSInteger)slot {
    _importSlot=slot;
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[UTTypeItem] asCopy:YES];
    picker.delegate=self;
    picker.allowsMultipleSelection=NO;
    [self presentViewController:picker animated:YES completion:nil];
}
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    (void)controller;
    NSURL *url=urls.firstObject; if (!url) return;
    NSFileManager *fm=NSFileManager.defaultManager;
    [fm createDirectoryAtPath:self.storage withIntermediateDirectories:YES attributes:nil error:NULL];
    NSString *target=[self storedFile:_importSlot==1];
    NSString *storage = self.storage;
    if (![[storage stringByResolvingSymlinksInPath] isEqualToString:[self.documents stringByAppendingPathComponent:kPantherFilesFolder]]) {
        [self updateStatus:@"Carpeta de importación no válida."]; return;
    }
    NSDictionary *existing = [fm attributesOfItemAtPath:target error:NULL];
    if (existing && ![existing[NSFileType] isEqualToString:NSFileTypeRegular]) {
        [self updateStatus:@"Archivo de importación no válido."]; return;
    }
    BOOL accessed=[url startAccessingSecurityScopedResource];
    NSData *data=[NSData dataWithContentsOfURL:url options:NSDataReadingMappedIfSafe error:NULL];
    if (accessed) [url stopAccessingSecurityScopedResource];
    BOOL ok=data && [data writeToFile:target options:NSDataWritingAtomic error:NULL];
    [self updateStatus:ok?@"Archivo importado correctamente.":@"No se pudo importar el archivo."];
}
- (void)toggleChanged:(UISwitch *)sender {
    BOOL desired=sender.on;
    NSString *target=[self safeDestination];
    if (!target) {
        sender.on=_active;
        [self showSwitchError:@"Indica un archivo válido dentro de Documents."];
        return;
    }
    NSString *source=[self storedFile:desired];
    NSDictionary *sourceAttrs = [NSFileManager.defaultManager attributesOfItemAtPath:source error:NULL];
    NSString *expectedSource = [[self.documents stringByAppendingPathComponent:kPantherFilesFolder] stringByAppendingPathComponent:source.lastPathComponent];
    NSData *data = [sourceAttrs[NSFileType] isEqualToString:NSFileTypeRegular] && [[source stringByResolvingSymlinksInPath] isEqualToString:expectedSource] ? [NSData dataWithContentsOfFile:source] : nil;
    if (!data) {
        sender.on=_active;
        [self showSwitchError:desired?@"Importa primero el archivo de encendido.":@"Importa primero el archivo de apagado."];
        return;
    }
    // Never allow the output to overwrite either imported source.
    if ([target isEqualToString:[self storedFile:YES]] || [target isEqualToString:[self storedFile:NO]]) {
        sender.on=_active; [self showSwitchError:@"Destino no permitido."]; return;
    }
    NSError *error=nil;
    if (![data writeToFile:target options:NSDataWritingAtomic error:&error]) {
        sender.on=_active; [self showSwitchError:error.localizedDescription ?: @"No se pudo escribir el destino."]; return;
    }
    _active=desired;
    [NSUserDefaults.standardUserDefaults setBool:desired forKey:kPantherFileActive];
    [NSUserDefaults.standardUserDefaults setObject:_destination.text forKey:kPantherFileDestination];
    [self updateStatus:desired?@"Activado: archivo aplicado.":@"Apagado: archivo aplicado."];
}
- (BOOL)textFieldShouldReturn:(UITextField *)textField { [textField resignFirstResponder]; return YES; }
@end
