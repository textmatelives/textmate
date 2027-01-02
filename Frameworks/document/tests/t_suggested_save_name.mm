#import "../src/OakDocument.h"

// suggestedSaveName offers a cleaned first line as the save-panel file
// name for untitled documents, falling back to “untitled” when the first
// non-blank line does not look like a title. Assertions compare the name
// without its extension, since the grammar extension depends on which
// bundles the test runner has loaded.

static NSString* SuggestedBaseNameForType (NSString* content, NSString* fileType)
{
	OakDocument* doc = [OakDocument documentWithString:content fileType:fileType customName:nil];
	return [[doc suggestedSaveName] stringByDeletingPathExtension];
}

static NSString* SuggestedBaseName (NSString* content)
{
	return SuggestedBaseNameForType(content, @"text.plain");
}

static BOOL SuggestedIsUntitledForType (NSString* content, NSString* fileType)
{
	return [SuggestedBaseNameForType(content, fileType) hasPrefix:@"untitled"];
}

static BOOL SuggestedIsUntitled (NSString* content)
{
	return SuggestedIsUntitledForType(content, @"text.plain");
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
	OAK_ASSERT(SuggestedIsUntitledForType(@"#!/usr/bin/env ruby\nputs 1", @"source.ruby"));
	OAK_ASSERT(SuggestedIsUntitledForType(@"<?xml version=\"1.0\"?>\n<root/>", @"text.xml"));
	OAK_ASSERT(SuggestedIsUntitledForType(@"#include <stdio.h>\nint main() {}", @"source.c"));
	OAK_ASSERT(SuggestedIsUntitledForType(@"import os\nprint(1)", @"source.python"));
	OAK_ASSERT(SuggestedIsUntitledForType(@"x = {a: 1}\nBody text.", @"source.python"));
	OAK_ASSERT(SuggestedIsUntitledForType(@"a/b testing\nBody text.", @"source.c"));
	OAK_ASSERT(SuggestedIsUntitledForType(@"if only we had known\nBody text.", @"source.python"));
}

void test_suggested_save_name_accepts_prose_keywords_and_skips_codeblocks ()
{
	// In prose grammars a keyword starter is a title, not code.
	OAK_ASSERT([SuggestedBaseNameForType(@"If only we had known\nBody text.", @"text.markdown") isEqualToString:@"If only we had known"]);
	OAK_ASSERT([SuggestedBaseNameForType(@"Let the data speak\nBody text.", @"text.markdown") isEqualToString:@"Let the data speak"]);

	// Fenced code blocks are skipped, in prose grammars only.
	OAK_ASSERT([SuggestedBaseNameForType(@"```\nif only we had known\n```\nReal Title Here\nBody text.", @"text.markdown") isEqualToString:@"Real Title Here"]);
	OAK_ASSERT(SuggestedIsUntitledForType(@"```\ncode only here\n```\n", @"text.markdown"));

	// Leading dots are stripped so the suggestion is not a hidden file.
	OAK_ASSERT([SuggestedBaseName(@"...and then it happened\nBody text.") isEqualToString:@"and then it happened"]);
	OAK_ASSERT([SuggestedBaseName(@".hidden start\nBody text.") isEqualToString:@"hidden start"]);
}

void test_suggested_save_name_rejects_short_and_empty_documents ()
{
	OAK_ASSERT(SuggestedIsUntitled(@"Hi\nBody text."));
	OAK_ASSERT(SuggestedIsUntitled(@""));
	OAK_ASSERT(SuggestedIsUntitled(@"\n\n"));
}

void test_suggested_save_name_handles_multibyte_titles ()
{
	// Multi-byte UTF-8 in the title survives cleaning and truncation.
	// (Invalid UTF-8 cannot be constructed here: documentWithData: trips
	// the utf8::is_valid assertion in Debug, so the nil-name guard in
	// suggestedSaveName stays defensive-only.)
	OakDocument* doc = [OakDocument documentWithString:@"Caf\u00e9 \u00dcber R\u00e9sultats\nBody text." fileType:@"text.plain" customName:nil];
	NSString* name = [doc suggestedSaveName];
	OAK_ASSERT(name != nil);
	OAK_ASSERT([[name stringByDeletingPathExtension] isEqualToString:@"Caf\u00e9 \u00dcber R\u00e9sultats"]);
}

void test_suggested_save_name_keeps_the_grammar_extension ()
{
	OakDocument* titled   = [OakDocument documentWithString:@"My Report Title\nBody." fileType:@"text.plain" customName:nil];
	OakDocument* untitled = [OakDocument documentWithString:@"#!/bin/sh\nBody." fileType:@"text.plain" customName:nil];
	OAK_ASSERT([[[titled suggestedSaveName] pathExtension] isEqualToString:[[untitled suggestedSaveName] pathExtension]]);
}
