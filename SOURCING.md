# Einkaufsführer / Bezugsquellen (DACH)

Übersicht möglicher Bezugsquellen (Privatkunden / Kleinmengen) für die Stückliste ([`out/bom.csv`](out/bom.csv)) und Zuschnittliste ([`out/cutlist.md`](out/cutlist.md)) der Standardvariante (`slim_flush`, `tip_and_roll`, `open_bays_dividers`, `laser_notched_flatbar`).

> **Wichtig vor dem ersten Zuschnitt:** Polster und Rollen sind in [`README.md`](README.md) und [`config.scad`](config.scad) als `[UNVERIFIED]` markiert. **Zuerst Polster und Rollen beschaffen**, reale Maße und Lochbilder nachmessen, in `config.scad` eintragen und `python3 scripts/verify_and_export.py` erneut ausführen — erst danach Holz und Stahl zuschneiden oder lasern lassen.

---

## 1. Polster (Pos. 51–52)

* **Teile:** Rückenpolster Grip Vinyl (~780×300×60 mm), Sitzpolster Grip Vinyl (~340×300×60 mm)
* **Bezugsquellen:**
  * **Fitness-Ersatzpolster:** z. B. Megafitness.shop (ATX-Ersatzpolster für Multibänke) oder Strengthshop.de (ggf. per Support-Anfrage). Bei US-Herstellern (z. B. Rogue Europe) auf mögliche Zoll- statt M8-Gewinde achten.
  * **DIY / lokaler Sattler:** 15 mm Multiplex-Trägerplatte + fester Verbundschaumstoff (**RG 120–140**, z. B. Schaumstofflager.de) + rutschfestes Kunstleder / Grip-Vinyl + M8-Einschlagmuttern.
* **Hinweis zum Lochbild:** Querabstand darf bei der Lehne maximal 40 mm (`back_hole_dy ≤ 40`) und beim Sitz maximal 150 mm (`seat_hole_dy ≤ 150`) betragen, sonst eigene M8-Einschlagmuttern setzen.

## 2. Rollen, Füße, Griff & Rohrstopfen (Pos. 46–48, 50)

* **Bockrollen seitlich, Ø75×24 PU/TPE non-marking, Tragkraft ≥ 100 kg (Pos. 46, 2 Stk):**
  * Rollendiscount.net, Rollen-Direkt.de oder Lenkrollenshop.de (Suchbegriff: *„Bockrolle seitliche Befestigung“* / *„Möbel-Seitenrolle“* / *„Apparaterolle seitlich“*, spurlos).
* **Gummifüße Ø40×20 mit M8-Gewindebolzen, hell / non-marking (Pos. 48, 4 Stk):**
  * Gummi-Metall-Puffer-Shop.de oder HUG Technik.
  * *Hinweis:* Standard-Gummipuffer (Typ D 40×20 M8) bestehen meist aus schwarzem Naturkautschuk (kann auf Parkett abfärben). Gezielt nach *hellgrau / TPE / PU / abriebfrei* oder nach **Stellfüßen Ø40 M8 mit grauer TPE-Sohle** suchen.
* **Bügelgriff, Lochabstand 180 mm, M8, Höhe 40 mm (Pos. 47, 1 Stk):**
  * Beschlaghandel oder Maschinenbau-Normteilehandel (Suchbegriff: *„Bügelgriff 180 mm M8“*).
* **Rohrstopfen 40×40×3 mit Gewinde M10, Stahl (Pos. 50, 2 Stk, Enden der Bodentraverse):**
  * Kunststoffstopfen.eu, 3D24 oder Beschlaghandel (*„Gewindestopfen Vierkant 40×40×3 M10“*).

## 3. Holz / Birke Multiplex (Pos. 1–2)

* **Teile:** Birke Multiplex 21 mm (1,30 m² netto) und 12 mm (0,09 m² netto)
* **Bezugsquellen:**
  * **Lokaler Holzfachhandel / Tischlerei (empfohlen):** Echte Birke Multiplex (Qualität BB/BB); bei fehlender Oberfräse können im Deckel gleich die zwei 9 mm tiefen Nuten für die Kerbleiter gefräst und die je zwei Fenster in den Seitenwänden ausgeschnitten werden (Maße in der Zuschnittliste).
  * **Baumarkt:** Bauhaus oder Hornbach (Zuschnitt vor Ort).
  * **Online-Zuschnitt:** Plattenzuschnitt24.de, Expresszuschnitt.de, TOSIZE.de oder Auprotec.

## 4. Stahl-Halbzeuge, Laserzuschnitt & Rastbolzen (Pos. 4–13)

* **Profile, Flachstähle & Winkel S235JR (Pos. 4–6, 8–10, 12–13):**
  * Online-Zuschnitt für Privatkunden: Metall-Express.de, GetYourSteel.de, Stahlshop.de, FixMetall.com oder Stahlhaus24.com.
  * Oft versandkostenfrei bzw. günstiger bei Längen > 1 m: lokaler Stahlhandel oder Schlosserei.
* **Laserzuschnitt Kerbleiter (Pos. 7, [`out/ladder.dxf`](out/ladder.dxf), 6 mm S235JR):**
  * Online-Laserbetriebe für Privatkunden mit DXF-Upload: Laserteile4you.de, Cutworks.com, Blechking.de, Feld-Eitorf.de, Taupitz.com oder 247TailorSteel.com.
  * *Hinweis:* Bei Laserfertigung entfällt Pos. 7 (Flachstahl 50×6) als Rohmaterial. Optional lohnt sich das Lasern ebenfalls für den **Scharnierbock (Pos. 6, 10 mm S235JR mit Bogenlangloch)**, die **Strebenarme (Pos. 4, 8 mm)** sowie die Quer-/Sitzträger mit Langlöchern (Pos. 8 & 5).
* **Rastbolzen Ø12 h9, 42CrMo4+QT, L = 104 mm mit 2× Nut DIN 471 (Pos. 11):**
  * Rohmaterial (Blankstahl 42CrMo4+QT Ø12 h9): Metall-Express.de, GetYourSteel.de oder FixMetall.com.
  * Die beiden Einstiche für Sicherungsringe DIN 471 d12 erfordern eine Drehbank (lokale Dreherei/Schlosserei oder CNC-Drehdienst).

## 5. Normteile, Schrauben, Rampa-Muffen & Blindnietmuttern (Pos. 15–16, 18–45)

* **Teile:** Zylinderschrauben DIN 912 (8.8), Senkschrauben DIN 7991 (8.8), Sicherungsmuttern DIN 985 (Klasse 8), Scheiben DIN 125 A / DIN 9021 / DIN 433 (M8, klein, für die Rail-Verschraubung im Rohr), Passscheiben DIN 988 (12×18×2), Sicherungsringe DIN 471 (d12), Blindnietmuttern Kleinflansch Stahl (M6/M8), Rampa-Muffen Typ B (M6×15 / M8×18).
* **Bezugsquellen (Einzelstückverkauf für Privatkunden):** Frantos.com, Wegertseder.com (Privatkunden-Shop) oder Schraubenking; Rampa-Muffen zusätzlich direkt über rampa.com oder Holzbeschlagshops (z. B. Lignoshop).
* **Festigkeitsklasse beachten:** Für alle tragenden Verbindungen (insbesondere M16-Scharnierbolzen, M12-Strebenlager, M8-Rahmen-/Leiterverschraubung, M6-Endanschlag) unbedingt **8.8 / Klasse 8** verwenden — keinen Baumarkt-4.6-Stahl und keinen Edelstahl A2.

## 6. Gleitlagerung Scharnier (Pos. 14 & 17)

* **Teile:** Bundlose Gleitbuchse Bronze/PTFE 16/18×30 (Normbezeichnung **`PAP 1630 P10`**, 2 Stk) & Anlaufscheibe PTFE/POM 16/30×2 (4 Stk).
* **Bezugsquellen:** 123kugellager.de oder Sturm-Kugellager-Shop.de (Privatkunden ab 1 Stk), alternativ Polymer-Gleitlager & Anlaufscheiben direkt von igus.

## 7. Gummi & Dämpfung (Pos. 3, 49)

* **EPDM-Gummimatte 4 mm (Pos. 3, 0,20 m²):** fiXXProfile.de, Diconfa.de, Fugendichtband24.de oder Gummiprofile24.de.
* **Gummipuffer selbstklebend Ø25×5 mm (Pos. 49, 6 Stk):** Gummi-/Schraubenshop, Baumarkt oder Online-Versandhandel.

---

## Abweichende Varianten (optional)

Positionsnummern und Mengen gelten nur für die Standardvariante. Stückliste einer anderen Variante erzeugen: `python3 scripts/verify_and_export.py -s <parameter>=<wert> -o <ordner>`.

* **`offset_cantilever` (frühere Standardvariante), zusätzlich:**
  * EPDM-Vierkant 25×8 mm als Gummilippe: Bezugsquellen wie Gummimatte. **Vollgummi** (kein weiches Moosgummi) wählen, damit Hantelscheiben sicher gehalten werden.
  * Rohrstopfen 40×40×3 mit Gewinde M8 (statt M10), Gewindestange DIN 976 (8.8) M10 und Hutmuttern DIN 1587 M10.
  * Moosgummi-Überzug für das Griffrohr Ø25 mm (statt Bügelgriff): Fahrrad-Schaumstoffgriff oder Moosgummischlauch (ID ~22–24 mm).
* **`workbench_casters` (Werkbank-Heberollen):** Sautershop, Dictum oder Online-Handel (z. B. Powertec / Bora).
* **`under_casters_50` (Lenkrollen Ø50, Rückenloch M10, Bauhöhe 72 mm):** Rollendiscount.net / Rollen-Direkt.de / Lenkrollenshop.de.
* **`dual_side_drawers` / `end_drawer` (Kugelauszüge 27 mm bzw. 45 mm ≥ 60 kg):** Teleskopschienen24.de, SO-Tech oder Lignoshop.
* **`bolted_pin_ladder`:** Ersetzt den Laserzuschnitt durch 2× Flachstahl 30×12 S235JR und 10× DIN 912 M10×50 (8.8); M10-Gewindebohrer erforderlich.

## Zusätzliches Verbrauchsmaterial & Werkzeug

* Mittelfeste Schraubensicherung (z. B. Loctite 243 — für M6-Anschlagzapfen bzw. Bolzenleiter)
* Kontaktkleber für das EPDM-Vierkantprofil (nur Varianten mit Seitenfächern)
* Korrosionsschutz / Lack für den S235JR-Stahl sowie Holzöl/-lack für das Birke-Multiplex
* Blindnietmutternzange (M6/M8) sowie ggf. Oberfräse (9-mm-Nuten im Deckel)
