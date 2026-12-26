/* ==========================================================================
   SUNSCAR — Vanilla Interactive Layer (Zero Dependencies)
   Data grounded strictly in data/stages.json, data/loadout.json & boss JSONs
   ========================================================================== */

(() => {
  'use strict';

  const REDUCED_MOTION = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;

  /* ------------------------------------------------------------------------
     1. Exact Campaign Boss Roster (11 Bosses in data/stages.json order)
     ------------------------------------------------------------------------ */
  const BOSSES = [
    {
      num: '01',
      id: 'dusk_talon',
      name: 'Dusk Talon',
      rank: 'Mini-boss',
      filter: 'mini',
      arena: 'Talon Roost',
      region: 'Sunscar Oasis',
      color: '#31ce9c',
      power: 'Flame Edge',
      powerColor: '#ff6b2b',
      hp: 1140,
      poise: 155,
      subtitle: 'The blade always comes back',
      mechanic: 'Throws a returning moon-blade crescent across the sand — sidestep the lane or parry-spin to hurl it straight back for a massive stun.',
      advice: 'Step aside or spin to return the blade.',
      phases: ['First flight', 'High wind', 'Nightfall'],
      parts: ['Beak (Hooked beak)', 'Fan (Dusk quill)', 'Disc (Moon shard)'],
      hazard: 'SANDSTORM  /  MOVE IN',
      entryPath: 'Opening Boss'
    },
    {
      num: '02',
      id: 'bone_bellower',
      name: 'Bone Bellower',
      rank: 'Mini-boss',
      filter: 'mini',
      arena: 'Echo Vault',
      region: 'Ribfall Gorge',
      color: '#f06c56',
      power: 'Bone Shatter',
      powerColor: '#f5e2b5',
      hp: 1320,
      poise: 164,
      subtitle: 'The gorge answers every roar',
      mechanic: 'Unleashes echoing sonic shockwaves with a single green safe gap — slip through the opening to stagger its ivory crest.',
      advice: 'Slip through the green gap to stun it.',
      phases: ['First call', 'Rumble', 'Fault line'],
      parts: ['Crest (Ivory crest)', 'Rattle (Hollow barb)', 'Drum (Rib drum)'],
      hazard: 'ROCKFALL  /  MOVE IN',
      entryPath: 'After Rib Narrows'
    },
    {
      num: '03',
      id: 'brineback',
      name: 'Brineback',
      rank: 'Mini-boss',
      filter: 'mini',
      arena: 'Salt Marsh',
      region: 'Tanglewater',
      color: '#22bcca',
      power: 'Storm Arc',
      powerColor: '#5aeaff',
      hp: 1520,
      poise: 181,
      subtitle: 'The tide carries a hidden current',
      mechanic: 'Electrifies either dry land or shallows beneath your feet — cross the shoreline and trap Brineback on the charged side for backlash damage.',
      advice: 'Cross the shore. Leave it on the marked side.',
      phases: ['Low tide', 'Rising tide', 'Undercurrent'],
      parts: ['Prong (Coral prong)', 'Fluke (Opal fin)', 'Shell (Sea glass)'],
      hazard: 'RISING TIDE  /  MOVE IN',
      entryPath: 'After Reef Run'
    },
    {
      num: '04',
      id: 'kilnfang',
      name: 'Kilnfang',
      rank: 'Mini-boss',
      filter: 'mini',
      arena: 'Glass Kiln',
      region: 'Cinder Steps',
      color: '#ffa934',
      power: 'Ember Nova',
      powerColor: '#ff9a2e',
      hp: 1690,
      poise: 188,
      subtitle: 'Even stone can burn',
      mechanic: 'Stalks you with a moving molten fuse ring inside rising lava — bait the locked blast directly under Kilnfang to shatter its footing.',
      advice: 'Bait the mark under it. Dash when it locks.',
      phases: ['Kindling', 'Smelting', 'White heat'],
      parts: ['Fang (Obsidian fang)', 'Anvil (Basalt knob)', 'Core (Ember heart)'],
      hazard: 'LAVA RISING  /  MOVE IN',
      entryPath: 'After Kiln Steps'
    },
    {
      num: '05',
      id: 'matriarch',
      name: 'Twin-Horn Matriarch',
      rank: 'Apex',
      filter: 'apex',
      arena: 'Drum Gate',
      region: 'Ribfall Gorge',
      color: '#31bdac',
      power: 'Iron Guard',
      powerColor: '#d7c090',
      hp: 1920,
      poise: 238,
      subtitle: 'The stone remembers every footfall',
      mechanic: 'Shakes the gorge with Drum Quakes and falling shale while armored tusks guard her front — parry the quake and charge her jade flank.',
      advice: 'Parry the quake. Charge her flank to break the drum.',
      phases: ['First call', 'Fault line', 'Last stand'],
      parts: ['Tusks (Ivory fork)', 'Maul (Maul knot)', 'Drum (Jade rib)'],
      hazard: 'FALLING ROCK  /  MOVE IN',
      entryPath: 'After Horn Divide'
    },
    {
      num: '06',
      id: 'leviathan',
      name: 'Mire Leviathan',
      rank: 'Apex',
      filter: 'apex',
      arena: 'Pearl Deep',
      region: 'Tanglewater',
      color: '#649bff',
      power: 'Siphon Fang',
      powerColor: '#58f2b5',
      hp: 2050,
      poise: 222,
      subtitle: 'What sinks below still calls your name',
      mechanic: 'Conjures pulling whirlpools and abyssal geysers from deep water — dash free of the undertow and crack the side gills to silence it.',
      advice: 'Dash out of the whirlpool. Break the side gills to stop it.',
      phases: ['Shallows', 'Undertow', 'High tide'],
      parts: ['Fangs (Pearl fang)', 'Fluke (Tidal barb)', 'Gills (Mire pearl)'],
      hazard: 'DEEP WATER  /  MOVE IN',
      entryPath: 'After Mire Channel'
    },
    {
      num: '07',
      id: 'cinderwing',
      name: 'Cinderwing',
      rank: 'Apex',
      filter: 'apex',
      arena: 'Ash Roost',
      region: 'Cinder Steps',
      color: '#ff7b2d',
      power: 'Phoenix Dash',
      powerColor: '#ff5338',
      hp: 2180,
      poise: 226,
      subtitle: 'From ashes, the sky takes flight',
      mechanic: 'Soars above attacks before plunging along burning ash lanes — parry the landing to snuff the fire trail or break a wing to ground it.',
      advice: 'Parry the landing to stop the fire. Charge the wing to ground it.',
      phases: ['First flight', 'Molten sky', 'Firestorm'],
      parts: ['Crest (Cinder crown)', 'Barb (Glass barb)', 'Wing (Ember vane)'],
      hazard: 'RISING LAVA  /  MOVE IN',
      entryPath: 'After Ember Ridge'
    },
    {
      num: '08',
      id: 'blight_stalker',
      name: 'Blight Stalker',
      rank: 'Apex',
      filter: 'apex',
      arena: 'Hush Grove',
      region: 'Sunken Canopy',
      color: '#b165e5',
      power: 'Venom Edge',
      powerColor: '#a8ff4f',
      hp: 2290,
      poise: 219,
      subtitle: 'Every root beneath you is listening',
      mechanic: 'Spreads slowing briar snares across spore fog — escape the ring before it snaps shut to stun the Stalker, or rupture its side pods.',
      advice: 'Escape the snare to stun it. Charge the side pods.',
      phases: ['Germination', 'Overgrowth', 'Night bloom'],
      parts: ['Crown (Thorn crown)', 'Thorns (Briar tip)', 'Pods (Spore pearl)'],
      hazard: 'SPORE FOG  /  MOVE IN',
      entryPath: 'After Spore Trail'
    },
    {
      num: '09',
      id: 'skybreaker_titan',
      name: 'Skybreaker Titan',
      rank: 'Apex',
      filter: 'apex',
      arena: 'Cloud Altar',
      region: 'Stormpeak Crags',
      color: '#3bc9ee',
      power: 'Thunder Cleave',
      powerColor: '#8cbfff',
      hp: 2470,
      poise: 242,
      subtitle: 'When the peaks answer, the sky breaks',
      mechanic: 'Calls towering Sky Strikes while storm walls close in — stand inside the blue rune to reflect lightning back into the Titan.',
      advice: 'Stand on the blue rune to reflect lightning.',
      phases: ['Thunderhead', 'Skyfall', 'Storm eye'],
      parts: ['Tusks (Thunder tusk)', 'Spur (Fulminite spur)', 'Coil (Storm core)'],
      hazard: 'STORM WALL  /  MOVE IN',
      entryPath: 'After Storm Spine'
    },
    {
      num: '10',
      id: 'sun_eater',
      name: 'The Sun Eater',
      rank: 'Apex',
      filter: 'apex',
      arena: 'Sunscar Oasis',
      region: 'Sunscar Oasis',
      color: '#ff9642',
      power: 'Solar Wrath',
      powerColor: '#ffd95e',
      hp: 2250,
      poise: 205,
      subtitle: 'The last light of Sunscar',
      mechanic: 'Eclipses the oasis in sweeping Solar Crowns and Black Sun blasts — shatter its Crown, Tail, and Mantle from all three angles.',
      advice: 'Charge from the front, flank or rear to break a part.',
      phases: ['High sun', 'Afterglow', 'Eclipse'],
      parts: ['Crown (Sun horn)', 'Tail (Sickle spine)', 'Mantle (Gilded scale)'],
      hazard: 'SOLAR ECLIPSE  /  MOVE IN',
      entryPath: 'After Sunscar Dunes'
    },
    {
      num: '11',
      id: 'void_regent',
      name: 'Void Regent',
      rank: 'True Final',
      filter: 'finale',
      arena: 'Starless Oasis',
      region: 'Starless Rift',
      color: '#b18aff',
      power: 'True Ending',
      powerColor: '#b18aff',
      hp: 2550,
      poise: 226,
      subtitle: 'A crown beyond the dying sun',
      mechanic: 'Commands shifting orbital bands of starfire as Harewarden fights by your side — hold inside the turquoise band when the stars align to stun the Regent.',
      advice: 'Stand in the turquoise band when the stars align.',
      phases: ['First light', 'Redshift', 'Totality'],
      parts: ['Crown (Ivory diadem)', 'Comet (Comet barb)', 'Star (Astral shard)'],
      hazard: 'STARS CLOSING  /  MOVE IN',
      entryPath: 'After Starless Rift · Harewarden Joins'
    }
  ];

  /* ------------------------------------------------------------------------
     2. 10 Boss-Slayer Elemental Powers (Exact match to data/boons.json)
     ------------------------------------------------------------------------ */
  const POWERS = [
    {
      name: 'Flame Edge',
      badge: 'Fire Weapon',
      color: '#ff6b2b',
      featured: true,
      source: 'Dusk Talon',
      stat: '6 Burn · 2.0s DoT',
      desc: 'Hits ignite enemies with burning damage over time and ignite your weapon with a living flame aura.',
      icon: '<path d="M12 2.5c.8 3.2 4.5 5 5.2 9.2A5.5 5.5 0 0 1 12 18.5a5.5 5.5 0 0 1-5.2-6.8C7.2 8.9 9.2 7.2 9.6 5.2c.5 1.3 1.4 2 2.2 2.4-.2-1.8-.3-3.6.2-5.1z" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round" fill="currentColor" fill-opacity="0.22"/><path d="M12 12.2c1.2 1.1 2 2.3 2 3.5a2 2 0 1 1-4 0c0-1.2.8-2.4 2-3.5z" fill="currentColor"/>'
    },
    {
      name: 'Bone Shatter',
      badge: 'Poise Break',
      color: '#f5e2b5',
      source: 'Bone Bellower',
      stat: '+25% Poise · 14 Shock',
      desc: '+25% poise damage and shock bursts on heavy or counter hits.',
      icon: '<path d="M12 3l3.2 6.8L21 12l-5.8 2.2L12 21l-3.2-6.8L3 12l5.8-2.2L12 3z" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round" fill="currentColor" fill-opacity="0.18"/>'
    },
    {
      name: 'Storm Arc',
      badge: 'Storm Aura',
      color: '#5aeaff',
      source: 'Brineback',
      stat: '10 DMG · 3 Chain Jumps',
      desc: 'Hits zap targets and nearby foes with chain lightning.',
      icon: '<path d="M13.5 2L5 13h6l-1.5 9L19 10.5h-6L13.5 2z" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round" fill="currentColor" fill-opacity="0.22"/>'
    },
    {
      name: 'Ember Nova',
      badge: 'Fire Ring',
      color: '#ff9a2e',
      source: 'Kilnfang',
      stat: '20 DMG · 165 Radius',
      desc: 'Every 3rd combo hit erupts in a fire ring.',
      icon: '<circle cx="12" cy="12" r="4" fill="currentColor" fill-opacity="0.35" stroke="currentColor" stroke-width="1.8"/><path d="M12 2.5v3M12 18.5v3M2.5 12h3M18.5 12h3M5.3 5.3l2.1 2.1M16.6 16.6l2.1 2.1M18.7 5.3l-2.1 2.1M7.4 16.6l-2.1 2.1" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"/>'
    },
    {
      name: 'Iron Guard',
      badge: 'Ward',
      color: '#d7c090',
      source: 'Twin-Horn Matriarch',
      stat: '-18% Taken · +20% Counter',
      desc: '-18% incoming damage and +20% counter damage.',
      icon: '<path d="M12 2.8L4.5 6v5.6c0 4.8 3.2 8.7 7.5 9.9 4.3-1.2 7.5-5.1 7.5-9.9V6L12 2.8z" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round" fill="currentColor" fill-opacity="0.2"/>'
    },
    {
      name: 'Siphon Fang',
      badge: 'Siphon',
      color: '#58f2b5',
      source: 'Mire Leviathan',
      stat: '+8 HP On Punish',
      desc: 'Counter and execution hits restore 8 HP.',
      icon: '<path d="M12 3c-2.5 4.2-6 7.5-6 11a6 6 0 0 0 12 0c0-3.5-3.5-6.8-6-11z" stroke="currentColor" stroke-width="1.8" fill="currentColor" fill-opacity="0.22"/><path d="M12 11v5M9.5 13.5h5" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"/>'
    },
    {
      name: 'Phoenix Dash',
      badge: 'Dash Burst',
      color: '#ff5338',
      source: 'Cinderwing',
      stat: '18 DMG · 125 Radius',
      desc: 'Dodging leaves behind a scorching burst.',
      icon: '<path d="M3 15c3.5-1 5.8-4.2 7.5-8.5 1.8 3.2 4.5 5 10.5 4-3.5 3-5.2 5.2-5.5 8.5-2.6-2.4-5.4-3-12.5-4z" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round" fill="currentColor" fill-opacity="0.22"/>'
    },
    {
      name: 'Venom Edge',
      badge: 'Venom Aura',
      color: '#a8ff4f',
      source: 'Blight Stalker',
      stat: '4 DMG × 4 Stacks · 2.5s',
      desc: 'Hits stack poison damage over time up to 4 stacks.',
      icon: '<path d="M12 3c4.2 0 7.5 3 7.5 6.8 0 4.6-4.1 8.4-7.5 11.2C8.6 18.2 4.5 14.4 4.5 9.8 4.5 6 7.8 3 12 3z" stroke="currentColor" stroke-width="1.8" fill="currentColor" fill-opacity="0.2"/><path d="M12 7v8M8.8 11c1.8 0 3.2 1.2 3.2 2.8M15.2 11c-1.8 0-3.2 1.2-3.2 2.8" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/>'
    },
    {
      name: 'Thunder Cleave',
      badge: 'Lightning',
      color: '#8cbfff',
      source: 'Skybreaker Titan',
      stat: '30 Bolt · 115 Radius',
      desc: 'Charged attacks call down a bolt of lightning.',
      icon: '<path d="M4 16l6.5-11 2.2 6L19 7l-6.5 12-2.2-6L4 16z" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round" fill="currentColor" fill-opacity="0.22"/>'
    },
    {
      name: 'Solar Wrath',
      badge: 'Solar Aura',
      color: '#ffd95e',
      source: 'The Sun Eater',
      stat: '+30% All Damage',
      desc: '+30% damage multiplier and blazing golden weapon aura.',
      icon: '<circle cx="12" cy="12" r="4.6" fill="currentColor" fill-opacity="0.28" stroke="currentColor" stroke-width="1.8"/><path d="M12 2l1.2 3.2h-2.4L12 2zm0 20l-1.2-3.2h2.4L12 22zM2 12l3.2-1.2v2.4L2 12zm20 0l-3.2 1.2v-2.4L22 12z" fill="currentColor"/>'
    }
  ];

  /* ------------------------------------------------------------------------
     3. 5 Unlockable Weapons (Exact stats from data/loadout.json & hunt.json)
     ------------------------------------------------------------------------ */
  const WEAPONS = [
    {
      id: 'spear',
      name: 'Spear',
      img: './assets/spear.png',
      pace: 'Balanced',
      skill: 'Pin and retrieve',
      accent: '#35d6b7',
      tip: 'Throw at a wall with T. Dash to rip the spear out.',
      unlock: 'Starter weapon — equipped by default',
      dmg: 68,
      reach: 82,
      speed: 72
    },
    {
      id: 'club',
      name: 'Obsidian Club',
      img: './assets/club.png',
      pace: 'Heavy',
      skill: 'Fault line',
      accent: '#f59238',
      tip: 'Charge a slam to shatter armor and send out a shockwave.',
      unlock: 'Unlock: Defeat Dusk Talon',
      dmg: 98,
      reach: 66,
      speed: 44
    },
    {
      id: 'twins',
      name: 'Flint Twin-Blades',
      img: './assets/twins.png',
      pace: 'Fast',
      skill: 'Open wounds',
      accent: '#6ae8d4',
      tip: 'Stack bleed with cuts. Dodge to refresh your spin.',
      unlock: 'Unlock: Defeat Bone Bellower',
      dmg: 54,
      reach: 54,
      speed: 98
    },
    {
      id: 'sling',
      name: 'Bone Sling-Staff',
      img: './assets/sling.png',
      pace: 'Mid-range',
      skill: 'Firestones',
      accent: '#ff9c39',
      tip: 'Aim at the ground. Lob firestones into tar to ignite it.',
      unlock: 'Unlock: Defeat Brineback',
      dmg: 74,
      reach: 100,
      speed: 62
    },
    {
      id: 'sword',
      name: 'Ashen Greatsword',
      img: './assets/sword.png',
      pace: 'Heavy',
      skill: 'Crimson cleave',
      accent: '#e8482f',
      tip: 'Wide sweeping blade with strong reach and armor-piercing heavy slash.',
      unlock: 'Unlock: Defeat Kilnfang',
      dmg: 95,
      reach: 90,
      speed: 55
    }
  ];

  /* ------------------------------------------------------------------------
     4. 10 Cursed Paths (Exact names, colors & runners from data/stages.json)
     ------------------------------------------------------------------------ */
  const PATHS = [
    { num: '01', name: 'Rib Narrows', runner: 'Ribclaw', species: 'Redcrest', pattern: 'Pounce then gore', next: 'Bone Bellower', colors: ['#fff0ca', '#442336', '#d67a45', '#ffe0a2'] },
    { num: '02', name: 'Reef Run', runner: 'Reef Spitter', species: 'Frillmaw', pattern: 'Ranged spit then close strike', next: 'Brineback', colors: ['#c0ffec', '#064761', '#14b2aa', '#81ffda'] },
    { num: '03', name: 'Kiln Steps', runner: 'Kiln Ram', species: 'Cinderjaw', pattern: 'Long straight charge', next: 'Kilnfang', colors: ['#ffcb93', '#8d2118', '#ff7626', '#ffd24b'] },
    { num: '04', name: 'Horn Divide', runner: 'Horn Guard', species: 'Stonehorn', pattern: 'Armored gore then rush', next: 'Twin-Horn Matriarch', colors: ['#ffba87', '#301827', '#9b5346', '#f7b35e'] },
    { num: '05', name: 'Mire Channel', runner: 'Mire Lurker', species: 'Dunefin', pattern: 'Burrow, erupt & close strike', next: 'Mire Leviathan', colors: ['#a4daba', '#102f38', '#377567', '#b8ed64'] },
    { num: '06', name: 'Ember Ridge', runner: 'Ember Kite', species: 'Redcrest', pattern: 'High leap then quick low dive', next: 'Cinderwing', colors: ['#ff9874', '#300f29', '#e04232', '#ffab54'] },
    { num: '07', name: 'Spore Trail', runner: 'Sporeback', species: 'Frillmaw', pattern: 'Two shots then eruption', next: 'Blight Stalker', colors: ['#d2f898', '#192839', '#4d8743', '#d7ff78'] },
    { num: '08', name: 'Storm Spine', runner: 'Storm Fang', species: 'Cinderjaw', pattern: 'Fast rush then leap', next: 'Skybreaker Titan', colors: ['#c6daff', '#1c2750', '#536eaf', '#a6f4ff'] },
    { num: '09', name: 'Sunscar Dunes', runner: 'Suncrest', species: 'Stonehorn', pattern: 'Armored sweep then heavy landing', next: 'The Sun Eater', colors: ['#fff1ce', '#08607d', '#19b7b7', '#ffe383'] },
    { num: '10', name: 'Starless Rift', runner: 'Rift Stalker', species: 'Redcrest', pattern: 'Erupt, charge & leap', next: 'Void Regent', colors: ['#e3d7ff', '#100d28', '#573888', '#d6aaff'] }
  ];

  /* ------------------------------------------------------------------------
     Renderers
     ------------------------------------------------------------------------ */
  function renderBosses() {
    const grid = document.getElementById('boss-grid');
    if (!grid) return;

    grid.innerHTML = BOSSES.map((b) => {
      const rankClass = b.filter === 'mini' ? 'rank-mini' : b.filter === 'apex' ? 'rank-apex' : 'rank-finale';
      const finaleClass = b.filter === 'finale' ? ' is-finale' : '';
      return `
        <article
          role="button"
          tabindex="0"
          class="boss-card reveal${finaleClass}"
          style="--accent: ${b.color}"
          data-rank="${b.filter}"
          data-boss-id="${b.id}"
          aria-label="Inspect ${b.name} dossier (${b.rank})"
        >
          <div class="boss-card-top">
            <span class="boss-num">#${b.num} · ${b.region}</span>
            <span class="rank-badge ${rankClass}">${b.rank}</span>
          </div>
          <div class="boss-title-group">
            <h3>${b.name}</h3>
            <span class="boss-arena">${b.arena}</span>
          </div>
          <p class="boss-mechanic">${b.mechanic}</p>
          <div class="boss-card-foot">
            <span class="power-unlock-chip" style="--accent: ${b.powerColor}">
              <i aria-hidden="true"></i>
              <span>${b.filter === 'finale' ? 'Victory · ' : 'Unlocks · '}${b.power}</span>
            </span>
            <span class="boss-more-hint">Dossier +</span>
          </div>
        </article>
      `;
    }).join('');
  }

  function renderPowers() {
    const grid = document.getElementById('powers-grid');
    if (!grid) return;

    grid.innerHTML = POWERS.map((p) => `
      <article class="power-card reveal${p.featured ? ' is-featured' : ''}" style="--p-color: ${p.color}">
        <div class="power-top-row">
          <div class="power-icon-wrap" aria-hidden="true">
            <svg viewBox="0 0 24 24" fill="none">${p.icon}</svg>
          </div>
          <span class="power-badge">${p.badge}</span>
        </div>
        <h3>${p.name}</h3>
        <span class="power-stat">${p.stat}</span>
        <p>${p.desc}</p>
        <div class="power-source">From ${p.source}</div>
      </article>
    `).join('');
  }

  function renderWeapons() {
    const grid = document.getElementById('weapons-grid');
    if (!grid) return;

    grid.innerHTML = WEAPONS.map((w) => `
      <article class="weapon-card reveal" style="--w-accent: ${w.accent}">
        <div class="weapon-pedestal">
          <img src="${w.img}" alt="${w.name}" loading="lazy" decoding="async" />
        </div>
        <div class="weapon-pace">
          <span>${w.pace}</span>
          <span>${w.id === 'spear' ? 'Starter' : 'Relic'}</span>
        </div>
        <h3>${w.name}</h3>
        <p class="weapon-skill">${w.skill}</p>
        <p class="weapon-tip">${w.tip}</p>
        <div class="weapon-bars" aria-label="Weapon profile">
          <div class="w-bar-row"><span>Power</span><div class="w-track"><div class="w-fill" style="width:${w.dmg}%"></div></div></div>
          <div class="w-bar-row"><span>Reach</span><div class="w-track"><div class="w-fill" style="width:${w.reach}%"></div></div></div>
          <div class="w-bar-row"><span>Speed</span><div class="w-track"><div class="w-fill" style="width:${w.speed}%"></div></div></div>
        </div>
        <div class="weapon-unlock">${w.unlock}</div>
      </article>
    `).join('');
  }

  function renderPaths() {
    const grid = document.getElementById('paths-grid');
    if (!grid) return;

    grid.innerHTML = PATHS.map((p) => `
      <article
        class="path-card reveal"
        style="--path-ink:${p.colors[0]}; --path-deep:${p.colors[1]}; --path-mid:${p.colors[2]}; --path-accent:${p.colors[3]}"
      >
        <div class="path-index" aria-hidden="true">${p.num}</div>
        <div class="path-info">
          <h3>${p.name}</h3>
          <p class="path-runner"><strong>${p.runner}</strong> (${p.species}) — ${p.pattern}</p>
        </div>
        <div class="path-dest">
          <span>Gate Leads To</span>
          <strong>${p.next} →</strong>
        </div>
      </article>
    `).join('');
  }

  /* ------------------------------------------------------------------------
     Boss Filter Tabs
     ------------------------------------------------------------------------ */
  function setupBossFilters() {
    const tabs = document.querySelectorAll('.filter-tab');
    tabs.forEach((tab) => {
      tab.addEventListener('click', () => {
        const filter = tab.dataset.filter;
        tabs.forEach((t) => {
          const active = t === tab;
          t.classList.toggle('is-active', active);
          t.setAttribute('aria-selected', String(active));
        });

        document.querySelectorAll('.boss-card').forEach((card) => {
          const show = filter === 'all' || card.dataset.rank === filter;
          card.classList.toggle('is-hidden', !show);
          if (show) card.classList.add('is-visible');
        });
      });
    });
  }

  /* ------------------------------------------------------------------------
     Boss Codex Modal
     ------------------------------------------------------------------------ */
  function setupCodexModal() {
    const modal = document.getElementById('codex-modal');
    const body = document.getElementById('codex-body');
    const dialog = modal ? modal.querySelector('.codex-dialog') : null;
    if (!modal || !body || !dialog) return;

    let lastTrigger = null;

    function openBoss(id, triggerEl) {
      const boss = BOSSES.find((b) => b.id === id);
      if (!boss) return;
      lastTrigger = triggerEl || null;
      dialog.style.setProperty('--modal-accent', boss.color);

      const rankClass = boss.filter === 'mini' ? 'rank-mini' : boss.filter === 'apex' ? 'rank-apex' : 'rank-finale';
      body.innerHTML = `
        <div class="codex-header">
          <span class="rank-badge ${rankClass}">#${boss.num} · ${boss.rank}</span>
          <h3 id="codex-title">${boss.name}</h3>
          <p class="codex-sub">“${boss.subtitle}”</p>
        </div>

        <div class="codex-stats">
          <div><span>Arena</span><strong>${boss.arena}</strong></div>
          <div><span>Base Health</span><strong>${boss.hp.toLocaleString()} HP</strong></div>
          <div><span>Base Poise</span><strong>${boss.poise} Poise</strong></div>
        </div>

        <p class="codex-advice"><strong>Hunter Advice:</strong> ${boss.advice}</p>

        <div class="codex-block">
          <h4>Signature Encounter</h4>
          <p style="margin:0; font-size:0.9rem; color:var(--sandstone-muted);">${boss.mechanic}</p>
        </div>

        <div class="codex-block">
          <h4>Combat Phases</h4>
          <div class="codex-chips">
            ${boss.phases.map((ph, idx) => `<span class="codex-chip"><strong>P${idx + 1}</strong> ${ph}</span>`).join('')}
          </div>
        </div>

        <div class="codex-block">
          <h4>Breakable Parts &amp; Fossils</h4>
          <div class="codex-chips">
            ${boss.parts.map((pt) => `<span class="codex-chip">${pt}</span>`).join('')}
          </div>
        </div>

        <div class="codex-block">
          <h4>Campaign Reward</h4>
          <div class="codex-chips">
            <span class="codex-chip"><strong>${boss.filter === 'finale' ? 'Ending' : 'Power'}:</strong> ${boss.power}</span>
            <span class="codex-chip">${boss.entryPath}</span>
          </div>
        </div>

        <div class="codex-hazard">PERIMETER WARNING: ${boss.hazard}</div>
      `;

      modal.hidden = false;
      document.body.style.overflow = 'hidden';
      const closeBtn = modal.querySelector('.codex-close');
      if (closeBtn) closeBtn.focus();
    }

    function closeModal() {
      if (modal.hidden) return;
      modal.hidden = true;
      document.body.style.overflow = '';
      if (lastTrigger) lastTrigger.focus();
    }

    const bossGrid = document.getElementById('boss-grid');
    bossGrid?.addEventListener('click', (e) => {
      const card = e.target.closest('.boss-card');
      if (card) openBoss(card.dataset.bossId, card);
    });
    bossGrid?.addEventListener('keydown', (e) => {
      if (e.key !== 'Enter' && e.key !== ' ') return;
      const card = e.target.closest('.boss-card');
      if (!card) return;
      e.preventDefault();
      openBoss(card.dataset.bossId, card);
    });

    modal.querySelectorAll('[data-close-modal]').forEach((el) => {
      el.addEventListener('click', closeModal);
    });

    window.addEventListener('keydown', (e) => {
      if (e.key === 'Escape' && !modal.hidden) closeModal();
    });
  }

  /* ------------------------------------------------------------------------
     Harewarden Pose Switcher (Single-Frame Sprite Sheet Showcase)
     ------------------------------------------------------------------------ */
  function setupHarewardenPoses() {
    const stage = document.getElementById('ally-stage');
    const buttons = document.querySelectorAll('.pose-btn');
    if (!stage || !buttons.length) return;

    let current = 0;
    let userPicked = false;

    function setPose(idx) {
      current = idx;
      stage.dataset.pose = String(idx);
      buttons.forEach((btn, i) => btn.classList.toggle('is-active', i === idx));
    }

    buttons.forEach((btn) => {
      btn.addEventListener('click', () => {
        userPicked = true;
        setPose(Number(btn.dataset.pose));
      });
    });

    if (!REDUCED_MOTION) {
      const cycle = [0, 1, 2, 0];
      let step = 0;
      window.setInterval(() => {
        if (userPicked || document.hidden) return;
        step = (step + 1) % cycle.length;
        setPose(cycle[step]);
      }, 2100);
    }
  }

  /* ------------------------------------------------------------------------
     Video Showcase Overlay & Graceful Error Handling
     ------------------------------------------------------------------------ */
  function setupVideoShowcase() {
    const video = document.getElementById('showcase-video');
    const playBtn = document.getElementById('video-play-btn');
    const fallback = document.getElementById('video-fallback');
    if (!video || !playBtn) return;

    playBtn.addEventListener('click', () => {
      playBtn.classList.add('is-hidden');
      const playPromise = video.play();
      if (playPromise && typeof playPromise.catch === 'function') {
        playPromise.catch(() => {
          playBtn.classList.remove('is-hidden');
        });
      }
    });

    video.addEventListener('play', () => playBtn.classList.add('is-hidden'));
    video.addEventListener('pause', () => {
      if (video.currentTime === 0 || video.ended) {
        playBtn.classList.remove('is-hidden');
      }
    });

    const source = video.querySelector('source');
    const showFallback = () => {
      playBtn.classList.add('is-hidden');
      if (fallback) fallback.hidden = false;
    };
    video.addEventListener('error', showFallback);
    if (source) source.addEventListener('error', showFallback);
  }

  /* ------------------------------------------------------------------------
     Sticky Header, Mobile Drawer & Active Nav Tracking
     ------------------------------------------------------------------------ */
  function setupNavigation() {
    const header = document.getElementById('site-header');
    const toggle = document.getElementById('menu-toggle');
    const mobileNav = document.getElementById('mobile-nav');
    const navLinks = document.querySelectorAll('.nav-links a');

    const onScroll = () => {
      if (header) header.classList.toggle('is-scrolled', window.scrollY > 24);
    };
    window.addEventListener('scroll', onScroll, { passive: true });
    onScroll();

    if (toggle && mobileNav) {
      toggle.addEventListener('click', () => {
        const open = toggle.getAttribute('aria-expanded') === 'true';
        toggle.setAttribute('aria-expanded', String(!open));
        mobileNav.hidden = open;
      });
      mobileNav.querySelectorAll('a').forEach((a) => {
        a.addEventListener('click', () => {
          toggle.setAttribute('aria-expanded', 'false');
          mobileNav.hidden = true;
        });
      });
    }

    if ('IntersectionObserver' in window) {
      const sections = document.querySelectorAll('section[id]');
      const observer = new IntersectionObserver((entries) => {
        entries.forEach((entry) => {
          if (!entry.isIntersecting) return;
          const id = entry.target.id;
          navLinks.forEach((link) => {
            link.classList.toggle('is-active', link.getAttribute('href') === `#${id}`);
          });
        });
      }, { rootMargin: '-40% 0px -50% 0px' });
      sections.forEach((s) => observer.observe(s));
    }
  }

  /* ------------------------------------------------------------------------
     Scroll Reveal Animations
     ------------------------------------------------------------------------ */
  function setupReveal() {
    const els = document.querySelectorAll('.reveal');
    if (!els.length) return;
    if (REDUCED_MOTION || !('IntersectionObserver' in window)) {
      els.forEach((el) => el.classList.add('is-visible'));
      return;
    }

    const observer = new IntersectionObserver((entries, obs) => {
      entries.forEach((entry) => {
        if (!entry.isIntersecting) return;
        entry.target.classList.add('is-visible');
        obs.unobserve(entry.target);
      });
    }, { threshold: 0.1, rootMargin: '0px 0px -36px 0px' });

    els.forEach((el) => observer.observe(el));
  }

  /* ------------------------------------------------------------------------
     Copy SHA-256 Checksum Button
     ------------------------------------------------------------------------ */
  function setupShaCopy() {
    const btn = document.getElementById('copy-sha');
    if (!btn) return;
    btn.addEventListener('click', async () => {
      const sha = btn.dataset.sha || '';
      try {
        await navigator.clipboard.writeText(sha);
        const prev = btn.textContent;
        btn.textContent = 'Copied!';
        window.setTimeout(() => { btn.textContent = prev; }, 1800);
      } catch {
        const el = document.getElementById('sha-value');
        if (el) {
          const range = document.createRange();
          range.selectNodeContents(el);
          const sel = window.getSelection();
          sel?.removeAllRanges();
          sel?.addRange(range);
        }
      }
    });
  }

  /* ------------------------------------------------------------------------
     Floating Ember Particles Canvas (Performant, Subtle, Atmospheric)
     ------------------------------------------------------------------------ */
  function setupEmberCanvas() {
    const canvas = document.getElementById('ember-canvas');
    if (!canvas || REDUCED_MOTION) return;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;

    let width = 0;
    let height = 0;
    let dpr = 1;
    let rafId = 0;
    const PALETTE = [
      [255, 190, 88],  // solar gold
      [245, 146, 56],  // blazing amber
      [232, 72, 47],   // crimson ember
      [53, 214, 183]   // rare oasis spark
    ];

    function resize() {
      dpr = Math.min(window.devicePixelRatio || 1, 2);
      width = window.innerWidth;
      height = window.innerHeight;
      canvas.width = Math.floor(width * dpr);
      canvas.height = Math.floor(height * dpr);
      canvas.style.width = `${width}px`;
      canvas.style.height = `${height}px`;
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    }

    const COUNT = Math.min(54, Math.max(24, Math.floor(window.innerWidth / 28)));
    const embers = Array.from({ length: COUNT }, (_, i) => makeEmber(true, i));

    function makeEmber(initial, idx) {
      const rareTeal = idx !== undefined ? idx % 13 === 0 : Math.random() < 0.08;
      const rgb = rareTeal ? PALETTE[3] : PALETTE[Math.floor(Math.random() * 3)];
      return {
        x: Math.random() * (width || 1280),
        y: initial ? Math.random() * (height || 720) : (height || 720) + 16,
        r: 1.1 + Math.random() * 2.5,
        vy: 0.25 + Math.random() * 0.72,
        vx: (Math.random() - 0.5) * 0.25,
        swayAmp: 0.25 + Math.random() * 0.65,
        swaySpeed: 0.008 + Math.random() * 0.014,
        phase: Math.random() * Math.PI * 2,
        alpha: 0.22 + Math.random() * 0.56,
        rgb
      };
    }

    function draw() {
      ctx.clearRect(0, 0, width, height);
      for (let i = 0; i < embers.length; i += 1) {
        const p = embers[i];
        p.phase += p.swaySpeed;
        p.y -= p.vy;
        p.x += p.vx + Math.sin(p.phase) * p.swayAmp;

        if (p.y < -18 || p.x < -20 || p.x > width + 20) {
          embers[i] = makeEmber(false, i);
          continue;
        }

        const flicker = 0.72 + Math.sin(p.phase * 2.2) * 0.28;
        const a = p.alpha * flicker;
        const [r, g, b] = p.rgb;

        const grad = ctx.createRadialGradient(p.x, p.y, 0, p.x, p.y, p.r * 4.2);
        grad.addColorStop(0, `rgba(${r}, ${g}, ${b}, ${a})`);
        grad.addColorStop(0.35, `rgba(${r}, ${g}, ${b}, ${a * 0.4})`);
        grad.addColorStop(1, `rgba(${r}, ${g}, ${b}, 0)`);

        ctx.fillStyle = grad;
        ctx.beginPath();
        ctx.arc(p.x, p.y, p.r * 4.2, 0, Math.PI * 2);
        ctx.fill();
      }
      rafId = window.requestAnimationFrame(draw);
    }

    resize();
    window.addEventListener('resize', resize, { passive: true });
    document.addEventListener('visibilitychange', () => {
      if (document.hidden) {
        window.cancelAnimationFrame(rafId);
      } else {
        rafId = window.requestAnimationFrame(draw);
      }
    });
    rafId = window.requestAnimationFrame(draw);
  }

  /* ------------------------------------------------------------------------
     Boot
     ------------------------------------------------------------------------ */
  function init() {
    renderBosses();
    renderPowers();
    renderWeapons();
    renderPaths();
    setupBossFilters();
    setupCodexModal();
    setupHarewardenPoses();
    setupVideoShowcase();
    setupNavigation();
    setupShaCopy();
    setupReveal();
    setupEmberCanvas();
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
