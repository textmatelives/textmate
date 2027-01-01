#import "../src/helpers/OakWebPreviewPrintStyle.h"
#import <ns/ns.h>

// Article is the default and is stored as nothing; Code stores @"technical".
// Anything else stored counts as Article. Setting a style notifies.
void test_print_style_mode_is_validated_stored_and_notified ()
{
	NSUserDefaults* defaults = NSUserDefaults.standardUserDefaults;
	id saved = [defaults objectForKey:kUserDefaultsWebPreviewPrintStyleKey];

	[defaults removeObjectForKey:kUserDefaultsWebPreviewPrintStyleKey];
	OAK_ASSERT_EQ(to_s(OakWebPreviewPrintStyleMode()), "article");

	[defaults setObject:@"sepia" forKey:kUserDefaultsWebPreviewPrintStyleKey];
	OAK_ASSERT_EQ(to_s(OakWebPreviewPrintStyleMode()), "article");

	[defaults setObject:@42 forKey:kUserDefaultsWebPreviewPrintStyleKey];
	OAK_ASSERT_EQ(to_s(OakWebPreviewPrintStyleMode()), "article");

	__block NSUInteger notifications = 0;
	id observer = [NSNotificationCenter.defaultCenter addObserverForName:OakWebPreviewPrintStyleDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification*){ ++notifications; }];

	OakWebPreviewSetPrintStyleMode(kOakWebPreviewPrintStyleTechnical);
	OAK_ASSERT_EQ(to_s(OakWebPreviewPrintStyleMode()), "technical");
	OAK_ASSERT_EQ(to_s([defaults stringForKey:kUserDefaultsWebPreviewPrintStyleKey]), "technical");
	OAK_ASSERT_EQ(notifications, 1);

	OakWebPreviewSetPrintStyleMode(kOakWebPreviewPrintStyleArticle); // the default: nothing stored
	OAK_ASSERT([defaults objectForKey:kUserDefaultsWebPreviewPrintStyleKey] == nil);
	OAK_ASSERT_EQ(notifications, 2);

	OakWebPreviewSetPrintStyleMode(@"sepia"); // unknown styles count as Article
	OAK_ASSERT([defaults objectForKey:kUserDefaultsWebPreviewPrintStyleKey] == nil);
	OAK_ASSERT_EQ(notifications, 3);

	[NSNotificationCenter.defaultCenter removeObserver:observer];
	if(saved)
			[defaults setObject:saved forKey:kUserDefaultsWebPreviewPrintStyleKey];
	else	[defaults removeObjectForKey:kUserDefaultsWebPreviewPrintStyleKey];
}

void test_print_style_script ()
{
	OAK_ASSERT([OakWebPreviewPrintStyleScript(kOakWebPreviewPrintStyleArticle) isEqualToString:@"document.documentElement.setAttribute('data-tm-print-style', 'article');"]);
	OAK_ASSERT([OakWebPreviewPrintStyleScript(kOakWebPreviewPrintStyleTechnical) isEqualToString:@"document.documentElement.setAttribute('data-tm-print-style', 'technical');"]);
	OAK_ASSERT([OakWebPreviewPrintStyleScript(@"sepia") isEqualToString:OakWebPreviewPrintStyleScript(kOakWebPreviewPrintStyleArticle)]);
	OAK_ASSERT([OakWebPreviewPrintStyleScript(nil) isEqualToString:OakWebPreviewPrintStyleScript(kOakWebPreviewPrintStyleArticle)]);
}
