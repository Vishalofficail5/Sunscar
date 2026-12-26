extends SceneTree
## Original weapon sprites. All grip lines pass through y = 100.
const HEAD := """<svg xmlns="http://www.w3.org/2000/svg" width="600" height="200" viewBox="0 0 600 200">
<defs>
<linearGradient id="wood" x2="0%" y2="100%">
<stop stop-color="#472129"/><stop offset=".32" stop-color="#e5a860"/><stop offset=".46" stop-color="#a4572b"/><stop offset=".85" stop-color="#5a2922"/><stop offset="1" stop-color="#2c1421"/></linearGradient>
<linearGradient id="bone" x2="0%" y2="100%">
<stop stop-color="#ffefbd"/><stop offset=".35" stop-color="#f9d998"/><stop offset=".7" stop-color="#bd7942"/><stop offset="1" stop-color="#734333"/></linearGradient>
<radialGradient id="ember"><stop stop-color="#fffdd3"/><stop offset=".5" stop-color="#ffbf32"/><stop offset=".82" stop-color="#e94e17"/><stop offset="1" stop-color="#9a2414"/></radialGradient>
</defs>"""
const CLUB := """
<path d="M305 80L342 49L382 40L410 45L445 19L502 14L552 30L588 70L593 119L572 158L521 181L471 173L461 165L450 169L374 148L364 138L327 132Z" fill="#23182a" stroke="#180f1f" stroke-width="8"/>
<path d="M324 83L349 55L402 49L434 62L452 27L506 19L547 36L535 77L492 91L452 81L405 95Z" fill="#69647c"/>
<path d="M332 90L390 61L440 69L480 43L532 58L586 85L541 110L505 98L490 127L412 118Z" fill="#42384f"/>
<path d="M334 100L396 106L420 131L470 123L520 143L567 119L551 157L521 170L486 166L464 146L448 157L375 135Z" fill="#30283d"/>
<path d="M407 50L434 60L447 24L498 18L453 39L440 72ZM551 37L583 74L553 60L540 87ZM570 147L589 100L576 117L566 146ZM393 76L359 64L347 77Z" fill="#b9ced3"/>
<path d="M362 96L411 98L429 90L449 94L475 64L514 51L481 72L460 99L498 122L541 114L496 133L448 105L429 101L405 110Z" fill="#f78025"/>
<path d="M442 99L464 94L492 124L451 103Z" fill="#fff097"/>
<g stroke="#331726" stroke-width="5" fill="url(#bone)"><path d="M359 56L389 13L416 51L386 65Z"/><path d="M394 143L431 142L440 188Z"/><path d="M536 50L581 26L572 69Z"/></g>
<path d="M326 69L353 52L375 143L347 132Z" fill="#22897c" stroke="#2c1925" stroke-width="5"/>
<path d="M334 69L349 60L353 76L339 81Z" fill="#84ebc0"/>"""
const TWINS := """
<path d="M163 92L209 58L374 45L364 59L450 38L521 29L591 12L554 68L515 93L476 103L471 113L398 136L281 150L241 139L173 128Z" fill="#302739" stroke="#1e1120" stroke-width="9"/>
<path d="M182 95L240 61L345 54L337 71L458 45L524 35L576 23L482 74L381 86L311 106Z" fill="#797795"/>
<path d="M190 99L232 65L297 95L416 58L390 85L485 75L537 46L453 108L279 133Z" fill="#44455c"/>
<path d="M177 110L300 114L407 95L509 64L578 24L540 67L490 91L469 94L464 107L376 127L272 141Z" fill="url(#bone)"/>
<path d="M297 109L399 96L500 67L582 21L532 62L420 99Z" fill="#fff5c9"/>
<path d="M212 67L310 56L251 71L231 92ZM378 67L469 40L455 57ZM474 42L543 29L495 47Z" fill="#d3e7ce"/>
<path d="M147 116L222 145L164 167L176 124L132 50L215 54L176 79L202 108Z" fill="url(#bone)" stroke="#301722" stroke-width="6"/>
<circle cx="172" cy="100" r="23" fill="#204947" stroke="#261524" stroke-width="6"/><path d="M170 80L188 101L170 116L157 98Z" fill="#6ce0c3"/>"""
const SLING := """
<path d="M49 106L352 82L422 77L477 22L564 17L592 40L525 44L491 53L460 93L505 145L556 157L589 181L495 177L419 121L95 115Z" fill="url(#bone)" stroke="#241525" stroke-width="7"/>
<path d="M255 94L420 80L483 29L554 22L483 41L422 91ZM445 108L504 153L565 167L496 159Z" fill="#fff1be"/>
<path d="M100 109L382 97L418 103L396 118L132 115Z" fill="#985429"/>
<path d="M562 36L482 98L560 164" fill="none" stroke="#381924" stroke-width="10"/>
<path d="M562 35L482 98L560 165" fill="none" stroke="#cb8341" stroke-width="4"/>
<circle cx="505" cy="99" r="39" fill="url(#ember)" stroke="#441822" stroke-width="6"/>
<path d="M506 64L481 98L505 133L498 101L520 89L513 72L529 82L521 96L530 121L543 99L525 71Z" fill="#842723"/>
<path d="M486 77L503 90L509 109L493 99Z" fill="#fffdd5"/>
<path d="M408 119Q390 166 326 150L342 166L338 179Q400 182 425 118Z" fill="#177369" stroke="#2c1721" stroke-width="5"/>
<path d="M407 133Q378 165 347 159L391 155Z" fill="#7ecfb3"/>"""

func _initialize() -> void:
	for id in ["club","twins","sling"]:
		var shaft := 175 if id == "twins" else 428
		var svg := HEAD + '<path d="M8 100L29 78L69 88L%d 80V118L61 114L30 123Z" fill="url(#wood)" stroke="#291727" stroke-width="6"/>' % shaft
		svg += {"club":CLUB,"twins":TWINS,"sling":SLING}[id]
		var binds := [[30,2],[75,4],[263,4]] if id == "club" else ([[25,2],[71,5]] if id == "twins" else [[42,3],[141,7],[363,5]])
		for section in binds:
			for i in section[1]:
				var pos: int = section[0]+i*11
				var ink := "#d99c50" if i==0 or pos<70 else ("#268b80" if pos>240 else "#6f3e31")
				svg += '<path transform="translate(%d 0)" d="M0 81L12 79L22 117L10 121Z" fill="%s" stroke="#321923" stroke-width="3"/>' % [pos,ink]
				svg += '<path transform="translate(%d 0)" d="M3 84L11 82L13 89L5 91Z" fill="#ffeac0" opacity=".71"/>' % pos
		var image := Image.new()
		if image.load_svg_from_string(svg+"</svg>",2.0) != OK:
			quit(1)
			return
		image.fix_alpha_edges()
		if image.save_png("res://assets/"+id+".png") != OK:
			quit(1)
			return
	print("M6_ART_OK")
	quit()
