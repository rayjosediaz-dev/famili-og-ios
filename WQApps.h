#import <UIKit/UIKit.h>

// Reapplies the pre-restore safety state after an interrupted restore.
// Call on the serial I/O queue before presenting the result to the user.
NSString *_Nullable wq_recover_interrupted_restore(void);

@interface WQAppsViewController : UITableViewController <UISearchResultsUpdating>
// Optional entry to the authorized Panther patch form. No container path is passed.
@property (nonatomic, copy, nullable) void (^pantherOpenPatches)(void);
// Opens Apps and, once the list is read, offers to restore this app's backup
// (from the App Backups long-press menu).
- (nonnull instancetype)initRestoringBundleID:(nonnull NSString *)bundleID;
@end
