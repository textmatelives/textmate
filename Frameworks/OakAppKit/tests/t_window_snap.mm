#import <OakAppKit/OakScaledContainerView.h>
#import <OakAppKit/OakUIConstructionFunctions.h>

static void inject (id value)
{
	NSDictionary* domain = value ? @{ kUserDefaultsUIFontScaleFactorKey: value } : @{ };
	[NSUserDefaults.standardUserDefaults setVolatileDomain:domain forName:NSArgumentDomain];
}

static NSView* contentOfSize (CGFloat width, CGFloat height)
{
	NSView* res = [[NSView alloc] initWithFrame:NSZeroRect];
	NSView* inner = [[NSView alloc] initWithFrame:NSZeroRect];
	inner.translatesAutoresizingMaskIntoConstraints = NO;
	[res addSubview:inner];
	[NSLayoutConstraint activateConstraints:@[
		[inner.widthAnchor constraintEqualToConstant:width],
		[inner.heightAnchor constraintEqualToConstant:height],
		[inner.leadingAnchor constraintEqualToAnchor:res.leadingAnchor],
		[inner.trailingAnchor constraintEqualToAnchor:res.trailingAnchor],
		[inner.topAnchor constraintEqualToAnchor:res.topAnchor],
		[inner.bottomAnchor constraintEqualToAnchor:res.bottomAnchor],
	]];
	return res;
}

static OakScaledContainerView* containerOfWindow (NSWindow* window)
{
	for(NSView* view in window.contentView.subviews)
	{
		if([view isKindOfClass:[OakScaledContainerView class]])
			return (OakScaledContainerView*)view;
	}
	return nil;
}

static CGFloat contentHeightOfWindow (NSWindow* window)
{
	return NSHeight([window contentRectForFrameRect:window.frame]);
}

void test_snap_window_to_content_grows_and_shrinks ()
{
	inject(@1);
	NSWindow* window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 400, 200) styleMask:NSWindowStyleMaskTitled backing:NSBackingStoreBuffered defer:NO];
	window.releasedWhenClosed = NO;
	OakSetScaledWindowContentView(window, contentOfSize(400, 50));

	OakScaledContainerView* container = containerOfWindow(window);
	OAK_ASSERT(container != nil);
	CGFloat want = container.intrinsicContentSize.height;
	OAK_ASSERT(want > 0);

	// Too short: grows to fit, top edge anchored.
	[window setContentSize:NSMakeSize(400, 10)];
	CGFloat maxY = NSMaxY(window.frame);
	OakSnapWindowToContent(window);
	OAK_ASSERT(fabs(contentHeightOfWindow(window) - want) < 0.5);
	OAK_ASSERT(fabs(NSMaxY(window.frame) - maxY) < 0.5);

	// Too tall: shrinks back to fit.
	[window setContentSize:NSMakeSize(400, 500)];
	maxY = NSMaxY(window.frame);
	OakSnapWindowToContent(window);
	OAK_ASSERT(fabs(contentHeightOfWindow(window) - want) < 0.5);
	OAK_ASSERT(fabs(NSMaxY(window.frame) - maxY) < 0.5);

	inject(nil);
}
