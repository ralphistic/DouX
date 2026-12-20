#import "TikTokHeaders.h"
#import "Settings/ViewController.h"
#import "common.h"

static BOOL DouXIsSettingsPlugin(id plugin) {
    return [plugin isKindOfClass:NSClassFromString(@"TTKSettingsBaseCellPlugin")] &&
        [[(TTKSettingsBaseCellPlugin *)plugin itemModel].identifier isEqualToString:@"doux_settings"];
}

static TTKSettingsBaseCellPlugin *DouXCreateSettingsPlugin(AWESettingsNormalSectionViewModel *section) {
    if (!section.context || ![section.sectionIdentifier isEqualToString:@"account"]) return nil;
    TTKSettingsBaseCellPlugin *plugin = [[NSClassFromString(@"TTKSettingsBaseCellPlugin") alloc] initWithPluginContext:section.context];
    AWESettingItemModel *item = [[NSClassFromString(@"AWESettingItemModel") alloc] initWithIdentifier:@"doux_settings"];
    if (!plugin || !item) return nil;
    item.title = @"DouX settings";
    item.detail = @"DouX settings";
    item.iconImage = [UIImage systemImageNamed:@"gear"];
    item.type = 99;
    plugin.itemModel = item;
    return plugin;
}

static void DouXEnsureSettingsRow(AWESettingsNormalSectionViewModel *section) {
    if (![section.sectionIdentifier isEqualToString:@"account"]) return;
    for (id plugin in section.modelsArray) {
        if (DouXIsSettingsPlugin(plugin)) return;
    }
    TTKSettingsBaseCellPlugin *plugin = DouXCreateSettingsPlugin(section);
    if (plugin) [section insertModel:plugin atIndex:0 animated:NO];
}

static void DouXOpenSettings(void) {
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[[ViewController alloc] init]];
    [topMostController() presentViewController:nav animated:YES completion:nil];
}

%hook TTKSettingsBaseCellPlugin
- (BOOL)isVisibleOnCollectionView {
    return DouXIsSettingsPlugin(self) ? YES : %orig;
}
- (void)didSelectItemAtIndex:(NSInteger)index {
    if (DouXIsSettingsPlugin(self)) { DouXOpenSettings(); return; }
    %orig;
}
- (void)didSelectItemAtIndexPath:(NSIndexPath *)indexPath keyword:(id)keyword {
    if (DouXIsSettingsPlugin(self)) { DouXOpenSettings(); return; }
    %orig;
}
%end

// The settings data can be rebuilt after viewDidLoad. Preserve the custom item
// only in the account section, and never duplicate it.
%hook AWEBaseListSectionViewModel
- (void)setModelsArray:(NSArray *)models {
    if ([self isKindOfClass:NSClassFromString(@"AWESettingsNormalSectionViewModel")] &&
        [models isKindOfClass:[NSArray class]]) {
        AWESettingsNormalSectionViewModel *section = (AWESettingsNormalSectionViewModel *)self;
        if ([section.sectionIdentifier isEqualToString:@"account"]) {
            for (id item in models) {
                if (DouXIsSettingsPlugin(item)) { %orig(models); return; }
            }
            TTKSettingsBaseCellPlugin *plugin = DouXCreateSettingsPlugin(section);
            if (plugin) {
                NSMutableArray *updated = [models mutableCopy];
                [updated insertObject:plugin atIndex:0];
                %orig(updated);
                return;
            }
        }
    }
    %orig;
}
%end

%hook AWESettingsNormalSectionViewModel
- (void)viewDidLoad {
    %orig;
    DouXEnsureSettingsRow(self);
}
- (void)viewDidAppear {
    %orig;
    DouXEnsureSettingsRow(self);
}
%end
