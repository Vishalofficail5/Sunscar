extends SceneTree
## Produce a single reusable, antialiased flint spear with bindings.
func _initialize() -> void:
	var svg := """<svg xmlns="http://www.w3.org/2000/svg" width="600" height="72" viewBox="0 0 600 72">
	<defs>
	<linearGradient id="timber" x2="0%" y2="100%">
	<stop stop-color="#53291e"/><stop offset=".24" stop-color="#f0bc6f"/>
	<stop offset=".4" stop-color="#b96739"/><stop offset=".72" stop-color="#733620"/><stop offset="1" stop-color="#331827"/>
	</linearGradient>
	<linearGradient id="jade" x2="0%" y2="100%">
	<stop stop-color="#174039"/><stop offset=".3" stop-color="#77d7ba"/><stop offset=".6" stop-color="#318c78"/><stop offset="1" stop-color="#10363a"/>
	</linearGradient>
	</defs>
	<path d="M3 35L25 26L44 29L444 28L500 25L520 34L508 45L24 45Z" fill="url(#timber)" stroke="#281626" stroke-width="3"/>
	<path d="M4 35L24 26L32 29L30 44L21 44Z" fill="#ead3a4" stroke="#38202b" stroke-width="3"/>
	<path d="M39 31L157 32L77 34ZM219 34L425 31L374 35Z" fill="#ffcf83" opacity=".72"/>
	<path d="M35 40L97 37L66 41ZM205 39L374 37L259 41Z" fill="#58281e"/>
	<path d="M474 34L494 12L513 14L519 10L545 16L542 20L561 19L596 35L548 52L526 54L524 58L505 55L491 59Z" stroke="#201622" stroke-width="4" fill="#29243a"/>
	<path d="M482 35L495 15L514 17L521 13L541 18L539 23L561 22L592 35L522 31Z" fill="#756377"/>
	<path d="M489 33L504 19L522 30L538 24L552 32L569 27L586 34L526 36Z" fill="#46425a"/>
	<path d="M491 39L507 52L527 41L539 50L559 40L584 36L529 36Z" fill="#41364a"/>
	<path d="M492 34L528 31L591 35L517 37Z" fill="#f9dca1"/>
	<path d="M494 16L519 12L543 17L521 16L505 19ZM542 22L561 21L588 32L558 24ZM492 56L512 52L498 51Z" fill="#ffedc1"/>
	<path d="M474 38Q459 59 433 54L440 64Q463 67 483 43Z" fill="#267f75" stroke="#2f1826" stroke-width="2"/>
	<path d="M477 43Q464 59 452 68L471 65L487 42Z" fill="#164942"/>
	"""
	for section in [[28,3],[141,7],[287,5],[437,6],[480,3]]:
		for i in section[1]:
			var x: int = section[0]+i*7
			var pigment := "url(#jade)" if section[0] == 437 else ("#d9a864" if section[0] in [28,480] else "#6b3728")
			svg += '<path transform="translate(%d 0)" d="M0 26L8 25L14 45L6 46Z" fill="%s" stroke="#361d25" stroke-width="1.7"/>' % [x,pigment]
			svg += '<path transform="translate(%d 0)" d="M2 29L8 28L9 31L3 33Z" fill="#fff0c2" opacity=".64"/>' % x
	svg += "</svg>"
	var img := Image.new()
	if img.load_svg_from_string(svg,2.0) != OK:
		quit(1)
		return
	img.fix_alpha_edges()
	quit(img.save_png("res://assets/flint_spear.png"))
