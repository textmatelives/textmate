#import <Foundation/Foundation.h>

// Print style of the HTML output views: the editorial Article sheet or the
// technical Code sheet (see themes.tmbundle's default/print.css, where the
// technical rules hang off the data-tm-print-style attribute set below).
// Shared by every output view and remembered across launches.

extern NSString* const kUserDefaultsWebPreviewPrintStyleKey; // absent = article
extern NSString* const OakWebPreviewPrintStyleDidChangeNotification;

extern NSString* const kOakWebPreviewPrintStyleArticle;   // @"article"
extern NSString* const kOakWebPreviewPrintStyleTechnical; // @"technical"

// The stored style: kOakWebPreviewPrintStyleArticle when nothing valid is stored.
NSString* OakWebPreviewPrintStyleMode ();

// Stores `style` (kOakWebPreviewPrintStyleArticle clears the key, an unknown
// value counts as article) and posts OakWebPreviewPrintStyleDidChangeNotification.
void OakWebPreviewSetPrintStyleMode (NSString* style);

// JavaScript that records `style` (validated, article for anything unknown)
// in the document element's data-tm-print-style attribute.
NSString* OakWebPreviewPrintStyleScript (NSString* style);
