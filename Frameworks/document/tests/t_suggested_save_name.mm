#import "../src/OakDocument.h"

// suggestedSaveName offers a cleaned first line as the save-panel file
// name for untitled documents, falling back to “untitled” when the first
// non-blank line does not look like a title. Assertions compare the name
// without its extension, since the grammar extension depends on which
// bundles the test runner has loaded.

static NSString* SuggestedBaseName (NSString* content)
{
	OakDocument* doc = [OakDocument documentWithString:content fileType:@"text.plain" customName:nil];
	return [[doc suggestedSaveName] stringByDeletingPathExtension];
}

static BOOL SuggestedIsUntitled (NSString* content)
{
	return [SuggestedBaseName(content) hasPrefix:@"untitled"];
}

void test_suggested_save_name_uses_plain_first_line ()
{
	OAK_ASSERT([SuggestedBaseName(@"My Report Title\nSecond line.") isEqualToString:@"My Report Title"]);
}

void test_suggested_save_name_skips_blank_lines_and_markdown_marks ()
{
	OAK_ASSERT([SuggestedBaseName(@"\n\n# Results and Discussion\nBody text.") isEqualToString:@"Results and Discussion"]);
	OAK_ASSERT([SuggestedBaseName(@"> Quoted Title\nBody text.") isEqualToString:@"Quoted Title"]);
}

void test_suggested_save_name_strips_quotes_and_colons ()
{
	OAK_ASSERT([SuggestedBaseName(@"\"Study: The Results\"\nBody text.") isEqualToString:@"Study The Results"]);
}

void test_suggested_save_name_truncates_at_a_word_boundary ()
{
	OAK_ASSERT([SuggestedBaseName(@"1234567890 1234567890 1234567890 1234567890 1234567890 1234567890 1234567890 end\nBody.") isEqualToString:@"1234567890 1234567890 1234567890 1234567890 1234567890"]);
}

void test_suggested_save_name_offers_comment_first_lines ()
{
	OAK_ASSERT([SuggestedBaseName(@"// TODO: fix the parser\nBody text.") isEqualToString:@"TODO fix the parser"]);
	OAK_ASSERT([SuggestedBaseName(@"/// Doc Title\nBody text.") isEqualToString:@"Doc Title"]);
	OAK_ASSERT([SuggestedBaseName(@"/* Big Analysis */\nBody text.") isEqualToString:@"Big Analysis"]);
	OAK_ASSERT([SuggestedBaseName(@"<!-- Method Notes -->\nBody text.") isEqualToString:@"Method Notes"]);
	OAK_ASSERT([SuggestedBaseName(@"-- Draft Notes\nBody text.") isEqualToString:@"Draft Notes"]);
	OAK_ASSERT([SuggestedBaseName(@"; Lisp Title\nBody text.") isEqualToString:@"Lisp Title"]);
	OAK_ASSERT([SuggestedBaseName(@"% Likelihood Model\nBody text.") isEqualToString:@"Likelihood Model"]);
	OAK_ASSERT([SuggestedBaseName(@"#Section Notes\nBody text.") isEqualToString:@"Section Notes"]);
	OAK_ASSERT(SuggestedIsUntitled(@"//\nBody text."));
}

void test_suggested_save_name_rejects_code_first_lines ()
{
	OAK_ASSERT(SuggestedIsUntitled(@"#!/usr/bin/env ruby\nputs 1"));
	OAK_ASSERT(SuggestedIsUntitled(@"<?xml version=\"1.0\"?>\n<root/>"));
	OAK_ASSERT(SuggestedIsUntitled(@"#include <stdio.h>\nint main() {}"));
	OAK_ASSERT(SuggestedIsUntitled(@"import os\nprint(1)"));
	OAK_ASSERT(SuggestedIsUntitled(@"x = {a: 1}\nBody text."));
	OAK_ASSERT(SuggestedIsUntitled(@"a/b testing\nBody text."));
}

void test_suggested_save_name_rejects_short_and_empty_documents ()
{
	OAK_ASSERT(SuggestedIsUntitled(@"Hi\nBody text."));
	OAK_ASSERT(SuggestedIsUntitled(@""));
	OAK_ASSERT(SuggestedIsUntitled(@"\n\n"));
}

void test_suggested_save_name_is_never_nil_for_invalid_utf8 ()
{
	// A lone 0xE9 byte is not valid UTF-8; converting it must not hand a
	// nil name to NSSavePanel (which asserts aString != nil).
	NSData* data     = [NSData dataWithBytes:"caf\xe9 title\nBody text." length:sizeof("caf\xe9 title\nBody text.") - 1];
	OakDocument* doc = [OakDocument documentWithData:data fileType:@"text.plain" customName:nil];
	NSString* name   = [doc suggestedSaveName];
	OAK_ASSERT(name != nil);
	OAK_ASSERT([name length] > 0);
}

void test_suggested_save_name_keeps_the_grammar_extension ()
{
	OakDocument* titled   = [OakDocument documentWithString:@"My Report Title\nBody." fileType:@"text.plain" customName:nil];
	OakDocument* untitled = [OakDocument documentWithString:@"#!/bin/sh\nBody." fileType:@"text.plain" customName:nil];
	OAK_ASSERT([[[titled suggestedSaveName] pathExtension] isEqualToString:[[untitled suggestedSaveName] pathExtension]]);
}
