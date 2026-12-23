// Panther file switch: imports two local files and copies the selected file
// to a user-chosen destination inside this app's Documents directory.
// The original destination is backed up before the first switch, and restored
// when the configuration is deleted. This feature never writes to another app.
#import <UIKit/UIKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

@interface WQPantherFilesViewController : UIViewController <UIDocumentPickerDelegate, UITextFieldDelegate>
@end

@implementation WQPantherFilesViewController {
    UILabel *_status;
    UIButton *_onFileButton;
    UIButton *_offFileButton;
    UITextField *_destination;
    UISwitch *_switch;
    NSInteger _importSlot;
    BOOL _active;
}
static NSString *const kPantherFilesFolder = @"PantherSwitch";
static NSString *const kPantherFileDestination = @"PantherSwitch.destination";
static NSString *const kPantherFileActive = @"PantherSwitch.active";
- (NSString *)storage { return [NSHomeDirectory() stringByAppendingPathComponent:[@"Documents" stringByAppendingPathComponent:kPantherFilesFolder]]; }
- (NSString *)storedFile:(BOOL)on { return [[self storage] stringByAppendingPathComponent:(on ? @"encender.dat" : @"apagar.dat")]; }
- (NSString *)safeDestination {
    NSString *name = [_destination.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (!name.length || [name containsString:@"/"] || [name isEqualToString:@"."] || [name isEqualToString:@".."]) return nil;
    return [[NSHomeDirectory() stringByAppendingPathComponent:@"Documents"] stringByAppendingPathComponent:name];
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
    UILabel *heading = [UILabel new];
    heading.text = @"ARCHIVOS DE ACTIVACIÓN";
    heading.textColor = UIColor.whiteColor;
    heading.font = [UIFont boldSystemFontOfSize:19];
    heading.textAlignment = NSTextAlignmentCenter;
    _onFileButton = [UIButton buttonWithType:UIButtonTypeSystem];
    _offFileButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [_onFileButton setTitle:@"＋  Importar archivo de encendido" forState:UIControlStateNormal];
    [_offFileButton setTitle:@"＋  Importar archivo de apagado" forState:UIControlStateNormal];
    [_onFileButton addTarget:self action:@selector(importOn) forControlEvents:UIControlEventTouchUpInside];
    [_offFileButton addTarget:self action:@selector(importOff) forControlEvents:UIControlEventTouchUpInside];
    _destination = [UITextField new];
    _destination.placeholder = @"Ejemplo: configuracion.json";
    _destination.text = [NSUserDefaults.standardUserDefaults stringForKey:kPantherFileDestination] ?: @"";
    _destination.textColor = UIColor.whiteColor;
    _destination.autocapitalizationType = UITextAutocapitalizationTypeNone;
    _destination.autocorrectionType = UITextAutocorrectionTypeNo;
    _destination.borderStyle = UITextBorderStyleRoundedRect;
    _destination.backgroundColor = [UIColor colorWithWhite:0.14 alpha:1];
    _destination.delegate = self;
    UILabel *pathTitle = [UILabel new];
    pathTitle.text = @"Destino en Documents (nombre de archivo)";
    pathTitle.textColor = UIColor.lightGrayColor;
    pathTitle.font = [UIFont systemFontOfSize:13];
    _switch = [UISwitch new];
    _switch.onTintColor = [UIColor colorWithRed:0.1 green:0.83 blue:0.3 alpha:1];
    [_switch addTarget:self action:@selector(toggleChanged:) forControlEvents:UIControlEventValueChanged];
    UILabel *switchLabel = [UILabel new];
    switchLabel.text = @"Encender / Apagar";
    switchLabel.textColor = UIColor.whiteColor;
    switchLabel.font = [UIFont boldSystemFontOfSize:18];
    UIStackView *switchRow = [[UIStackView alloc] initWithArrangedSubviews:@[switchLabel, _switch]];
    switchRow.axis = UILayoutConstraintAxisHorizontal;
    switchRow.alignment = UIStackViewAlignmentCenter;
    switchRow.distribution = UIStackViewDistributionEqualSpacing;
    UILabel *help = [UILabel new];
    help.text = @"Los archivos se guardan en esta app. Al cambiar el interruptor, se copia el archivo correspondiente al destino indicado. No modifica otras apps.";
    help.numberOfLines = 0;
    help.textColor = UIColor.lightGrayColor;
    help.font = [UIFont systemFontOfSize:12];
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[heading, _onFileButton, _offFileButton, pathTitle, _destination, switchRow, _status, help]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 16;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:stack];
    for (UIButton *b in @[_onFileButton,_offFileButton]) {
        b.backgroundColor = red; b.tintColor = UIColor.whiteColor;
        b.layer.cornerRadius = 12;
        UIButtonConfiguration *configuration = [UIButtonConfiguration plainButtonConfiguration];
        configuration.contentInsets = NSDirectionalEdgeInsetsMake(14, 8, 14, 8);
        configuration.baseForegroundColor = UIColor.whiteColor;
        b.configuration = configuration;
        [b.heightAnchor constraintGreaterThanOrEqualToConstant:50].active = YES;
    }
    [_destination.heightAnchor constraintEqualToConstant:48].active = YES;
    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor constant:22],
        [stack.trailingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor constant:-22],
        [stack.bottomAnchor constraintLessThanOrEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor constant:-24],
        [stack.centerYAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.centerYAnchor constant:45]
    ]];
    _active = [NSUserDefaults.standardUserDefaults boolForKey:kPantherFileActive];
    _switch.on = _active;
    [self updateStatus:nil];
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
    NSURL *url=urls.firstObject; if (!url) return;
    NSFileManager *fm=NSFileManager.defaultManager;
    [fm createDirectoryAtPath:self.storage withIntermediateDirectories:YES attributes:nil error:nil];
    NSString *target=[self storedFile:_importSlot==1];
    BOOL accessed=[url startAccessingSecurityScopedResource];
    NSData *data=[NSData dataWithContentsOfURL:url options:NSDataReadingMappedIfSafe error:nil];
    if (accessed) [url stopAccessingSecurityScopedResource];
    BOOL ok=data && [data writeToFile:target options:NSDataWritingAtomic error:nil];
    [self updateStatus:ok?@"Archivo importado correctamente.":@"No se pudo importar el archivo."];
}
- (void)toggleChanged:(UISwitch *)sender {
    BOOL desired=sender.on;
    NSString *target=[self safeDestination];
    if (!target) {
        sender.on=_active;
        [self updateStatus:@"Indica un nombre de archivo válido en Documents."];
        return;
    }
    NSString *source=[self storedFile:desired];
    NSData *data=[NSData dataWithContentsOfFile:source];
    if (!data) {
        sender.on=_active;
        [self updateStatus:desired?@"Importa primero el archivo de encendido.":@"Importa primero el archivo de apagado."];
        return;
    }
    // Never allow the output to overwrite either imported source.
    if ([target isEqualToString:[self storedFile:YES]] || [target isEqualToString:[self storedFile:NO]]) {
        sender.on=_active; [self updateStatus:@"Destino no permitido."]; return;
    }
    NSError *error=nil;
    if (![data writeToFile:target options:NSDataWritingAtomic error:&error]) {
        sender.on=_active; [self updateStatus:error.localizedDescription ?: @"No se pudo escribir el destino."]; return;
    }
    _active=desired;
    [NSUserDefaults.standardUserDefaults setBool:desired forKey:kPantherFileActive];
    [NSUserDefaults.standardUserDefaults setObject:_destination.text forKey:kPantherFileDestination];
    [self updateStatus:desired?@"Activado: archivo aplicado.":@"Apagado: archivo aplicado."];
}
- (BOOL)textFieldShouldReturn:(UITextField *)textField { [textField resignFirstResponder]; return YES; }
@end
