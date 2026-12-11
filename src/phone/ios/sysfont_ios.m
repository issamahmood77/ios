/* The system's own faces (SF Pro, SF Arabic) for the app's words: their files found through Core Text and read by
   FreeType from where iOS keeps them (nothing of Apple's is bundled). ui/text.c falls back to Inter and Cairo when
   a file is not there or cannot be read. */
#import <CoreText/CoreText.h>
#import <Foundation/Foundation.h>
#include <string.h>

static int font_file(CTFontRef f, char *out, size_t cap) {
  if (!f) return 0; int ok = 0;
  CFURLRef u = (CFURLRef)CTFontCopyAttribute(f, kCTFontURLAttribute);
  if (u) { ok = CFURLGetFileSystemRepresentation(u, true, (UInt8 *)out, (CFIndex)cap) ? 1 : 0; CFRelease(u); }
  return ok && out[0];
}
/* arabic 0: the system's UI face (SF Pro); 1: the face it uses for Arabic letters (SF Arabic) */
int pplat_sysfont_path(int arabic, char *out, size_t cap) {
  if (!out || cap < 8) return 0; out[0] = 0;
  CTFontRef ui = CTFontCreateUIFontForLanguage(kCTFontUIFontSystem, 17, NULL); if (!ui) return 0;
  int ok;
  if (!arabic) ok = font_file(ui, out, cap);
  else { CFStringRef s = CFStringCreateWithCString(NULL, "\xd8\xb9\xd8\xb1\xd8\xa8\xd9\x8a", kCFStringEncodingUTF8); /* (Arabic letters) */
    CTFontRef ar = s ? CTFontCreateForString(ui, s, CFRangeMake(0, CFStringGetLength(s))) : NULL; ok = font_file(ar, out, cap); if (ar) CFRelease(ar); if (s) CFRelease(s); }
  CFRelease(ui);
  return ok;
}
