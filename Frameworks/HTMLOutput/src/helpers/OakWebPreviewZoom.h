#import <Foundation/Foundation.h>

// Zoom of the HTML output views, on top of the interface scale factor.
// Shared by every output view and remembered across launches.

extern NSString* const kUserDefaultsWebPreviewZoomKey;
extern NSString* const OakWebPreviewZoomDidChangeNotification;

extern double const kOakWebPreviewZoomMinimum;
extern double const kOakWebPreviewZoomMaximum;

// One step up (+1) or down (-1) from `zoom`, clamped to the range.
double OakWebPreviewZoomStep (double zoom, int direction);

// The remembered zoom, 1.0 when nothing is stored or the value is out of range.
double OakWebPreviewZoom ();

// Stores `zoom` (clamped) and posts OakWebPreviewZoomDidChangeNotification.
void OakWebPreviewSetZoom (double zoom);

// JavaScript that stores `zoom` (clamped) in the `--tm-print-zoom` CSS custom
// property on the document element, where the print stylesheet reads it to
// scale the printed page. Printing itself must not use the zoom as the print
// scaling factor: WebKit tiles the laid-out page horizontally instead of
// rewrapping it (see OakHTMLOutputView's printDocument:).
NSString* OakWebPreviewPrintZoomScript (double zoom);
