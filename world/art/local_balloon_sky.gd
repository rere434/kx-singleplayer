extends RefCounted
## Original vector redraw encoded as text to work on new source trees and in PCK without editor imports.
const SVG="""<svg xmlns="http://www.w3.org/2000/svg" width="800" height="506" viewBox="0 0 800 506">
 <defs>
  <linearGradient id="sky" x1="0" y1="0" x2="0.1" y2="1"><stop stop-color="#148ac7"/><stop offset=".42" stop-color="#55c2df"/><stop offset=".76" stop-color="#afdfdf"/><stop offset="1" stop-color="#faf5dc"/></linearGradient>
  <radialGradient id="illum"><stop stop-color="#fff9d9" stop-opacity=".45"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient>
  <linearGradient id="cloud" x1=".25" y1="0" x2=".25" y2="1"><stop stop-color="#fffdf0" stop-opacity=".77"/><stop offset="1" stop-color="#dceae7" stop-opacity=".25"/></linearGradient>
  <linearGradient id="far" x1="0" y1="0" x2=".4" y2="1"><stop stop-color="#d6eff1" stop-opacity=".5"/><stop offset="1" stop-color="#f8f6e4" stop-opacity=".22"/></linearGradient>
 </defs>
 <rect width="800" height="506" fill="url(#sky)"/>
 <ellipse cx="515" cy="15" rx="320" ry="450" fill="url(#illum)"/>
 <g fill="#ecfcf0" opacity=".085">
  <path d="M441 -25L485 -25 133 506 18 506Z"/><path d="M499 -25L516 -25 387 506 307 506Z"/><path d="M531 -25L552 -25 686 506 575 506Z"/><path d="M585 -25L604 -25 800 284 800 464Z"/>
 </g>
 <g fill="none" opacity=".35" stroke-width="7" stroke-linecap="round">
  <path d="M92 506Q250 260 422 506" stroke="#f5a5ab"/>
  <path d="M99 506Q250 275 415 506" stroke="#f8c59c"/>
  <path d="M106 506Q250 290 408 506" stroke="#f2e2a3"/>
  <path d="M113 506Q250 305 401 506" stroke="#b8dfad"/>
  <path d="M120 506Q250 320 394 506" stroke="#b3e2ea"/>
  <path d="M127 506Q250 335 387 506" stroke="#d2c3e9"/>
 </g>
 <path fill="url(#far)" d="M0 189Q38 165 62 188Q94 155 126 182Q163 186 170 227Q207 207 239 232Q262 243 280 268Q222 294 184 282Q133 312 84 281Q40 304 0 263Z"/>
 <path fill="url(#far)" d="M800 108Q765 100 739 124Q714 114 693 138Q666 133 650 157Q607 153 593 180Q632 199 697 191Q741 214 800 187Z"/>
 <path fill="url(#cloud)" d="M0 319Q36 296 68 324Q88 300 126 314Q153 332 157 354Q188 337 221 353Q246 365 260 386Q324 368 345 411Q417 406 451 456L460 506H0Z"/>
 <path fill="url(#cloud)" d="M800 374Q760 362 744 388Q715 370 683 396Q648 394 626 428Q579 414 552 451Q496 450 477 506H800Z"/>
 <path fill="#fff" opacity=".24" d="M0 394Q70 365 101 404Q133 400 160 430Q226 417 257 454Q319 431 363 473Q422 458 450 506H0Z"/>
 <g fill="#fffade" opacity=".55"><circle cx="98" cy="76" r="1.5"/><circle cx="228" cy="168" r="2"/><circle cx="371" cy="97" r="2"/><circle cx="555" cy="244" r="2"/><circle cx="718" cy="85" r="1.3"/></g>
</svg>
"""
static func texture()->Texture2D:
	var image=Image.new()
	return ImageTexture.create_from_image(image) if image.load_svg_from_string(SVG)==OK else null
