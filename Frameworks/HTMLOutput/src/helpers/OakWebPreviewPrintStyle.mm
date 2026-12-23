#import "OakWebPreviewPrintStyle.h"

NSString* const kUserDefaultsWebPreviewPrintStyleKey         = @"webPreviewPrintStyle";
NSString* const OakWebPreviewPrintStyleDidChangeNotification = @"OakWebPreviewPrintStyleDidChangeNotification";

NSString* const kOakWebPreviewPrintStyleArticle   = @"article";
NSString* const kOakWebPreviewPrintStyleTechnical = @"technical";

static NSString* validatedPrintStyle (NSString* style)
{
	return [style isEqualToString:kOakWebPreviewPrintStyleTechnical] ? kOakWebPreviewPrintStyleTechnical : kOakWebPreviewPrintStyleArticle;
}

NSString* OakWebPreviewPrintStyleMode ()
{
	return validatedPrintStyle([NSUserDefaults.standardUserDefaults stringForKey:kUserDefaultsWebPreviewPrintStyleKey]);
}

void OakWebPreviewSetPrintStyleMode (NSString* style)
{
	if([validatedPrintStyle(style) isEqualToString:kOakWebPreviewPrintStyleTechnical])
			[NSUserDefaults.standardUserDefaults setObject:kOakWebPreviewPrintStyleTechnical forKey:kUserDefaultsWebPreviewPrintStyleKey];
	else	[NSUserDefaults.standardUserDefaults removeObjectForKey:kUserDefaultsWebPreviewPrintStyleKey]; // article is the default: nothing stored
	[NSNotificationCenter.defaultCenter postNotificationName:OakWebPreviewPrintStyleDidChangeNotification object:nil];
}

NSString* OakWebPreviewPrintStyleScript (NSString* style)
{
	// validatedPrintStyle leaves only two constant values, so the quoted
	// attribute value needs no escaping.
	return [NSString stringWithFormat:@"document.documentElement.setAttribute('data-tm-print-style', '%@');", validatedPrintStyle(style)];
}
