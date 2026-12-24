# DIY-Schrägbank mit Stauraum (OpenSCAD, parametrisch)

Schrägbank 0–55° auf Multiplex-Korpus, vollständig geschraubt (keine Schweißnaht). `config.scad` ist die einzige Quelle aller Maße. Das Python-Skript liest sie per Echo aus, prüft Geometrie und Statik und erzeugt alle Ausgaben.

![45°](out/png/iso_045.png)

## Benutzung

Voraussetzungen: OpenSCAD ≥ 2021.01, Python ≥ 3.10, auf headless Linux zusätzlich `xvfb`.

```bash
pip install -r requirements.txt
```

```bash
python3 scripts/verify_and_export.py
```

```bash
python3 scripts/verify_and_export.py -s storage_variant=end_drawer -o out_end_drawer
```

```bash
python3 scripts/verify_and_export.py --check-only --all-variants
```

```bash
python3 -m pytest scripts/tests
```

Exit-Code 1 bei jedem `FAIL`. Gerenderte Komponenten liegen in `out/.cache` (Schlüssel: Hash der CSG). Der erste Lauf dauert deshalb deutlich länger als die folgenden.

| Ausgabe | Inhalt |
|---|---|
| `out/stl/*.stl` | Baugruppen in Montagelage, dazu `assembly_000…055.stl` (nicht versioniert, 28 MB) |
| `out/png/*.png` | Ansichten, Schnitte, Explosion |
| `out/exploded.png`, `out/exploded.pdf` | Explosionszeichnung mit Positionsnummern und Stückzahlen |
| `out/ladder.dxf` | Laserkontur der Kerbleiter (2 Stück) |
| `out/bom.csv`, `out/cutlist.md` | Stückliste (`;`-getrennt, UTF-8 mit BOM), Zuschnittliste |
| `out/calcs.txt` | Berechnungsprotokoll |
| `out/variants.md` | Prüfergebnis aller 66 Variantenkombinationen |

In der GUI `assembly.scad` öffnen. Schalter: `backrest_angle_deg`, `section_view`, `section_y`, `explode`, `show_pads`, `show_equipment`, `export_part`.

![Explosionszeichnung](out/exploded.png)

## Varianten

| Parameter | Werte (erster = Default) |
|---|---|
| `leg_drive_variant` | `slim_flush`, `offset_cantilever`, `narrow_outrigger`, `full_box` |
| `mobility_variant` | `tip_and_roll`, `workbench_casters`, `under_casters_50` |
| `storage_variant` | `open_bays_dividers`, `dual_side_drawers`, `end_drawer` |
| `ladder_variant` | `laser_notched_flatbar`, `bolted_pin_ladder` |
| `backrest_angle_deg` | `0`, `15`, `30`, `45`, `55` |

Konstruktive Festlegungen:

- **Stack-Up:** 60 + 50 + 21 + 274 + 4 + 21 + 20 = 450 mm. Mit `under_casters_50` sinkt `h_storage_int` auf 222 mm.
- **Nested Frame:** Lehnenholme 40x30x3 liegen bei 0° zwischen den Basisrails 40x40x3. Die Rails stehen genau über den Mittelstegen.
- **Kerbleiter:** Der 50 mm hohe Flachstahl würde 50 mm über Deck reichen, dort liegen aber die Querträger. Er sitzt deshalb 9 mm tief in einer Nut im Deckel.
- **Bolzenleiter:** Zwei liegende Flachstähle 30x12 mit stehenden M10-Bolzen, von unten durch den Deckel eingeschraubt. Querliegende Sprossen scheiden aus, weil die Strebe bei 0° in derselben Ebene liegt.
- **Anschläge:** 0° über Gummipuffer auf den Rails, Endanschlag bei 57° über Zapfen M6 im Bogenlangloch des Scharnierbocks.
- **`slim_flush` (Default):** Die beiden Stege unter den Rails sind zugleich die Außenwände. Der Korpus ist 249 mm breit, der Deckel 300 mm wie das Polster. Über 150 mm Höhe steht nur Verschraubung bis 3 mm je Seite über, die Ellenbogen bleiben beim Bankdrücken frei. Die Box reicht bis 40 mm vor die Sitzvorderkante, davor sitzt nur der Kippgriff. Vorn stehen die Gummifüße direkt unter der Box, Stützen oder Traversen unter dem Sitz gibt es nicht. Den seitlichen Stand sichert eine 580 mm breite Bodentraverse am Kopfende. Scheiben stehen als Paket quer im Kanal, die KH-Stangen liegen im langen Fenster daneben.
- **`slim_flush`, Rails:** M8 senkrecht durch den unteren Rail-Flansch in Rampa-Muffen der Stege, Zugang über Bohrungen d15 im oberen Flansch.
- **Cantilever-Stütze:** zwei Rohre 40x40x3 innerhalb der Polsterbreite. Mit `under_casters_50` entfallen sie, damit die Bank rollt. Der Nachweis des Kragarms gilt ohne Stütze.
- **`narrow_outrigger`:** Der Korpus beginnt 98 mm hinter der Polsterkante, die Traversen liegen außen vor den Stirnwänden, der Deckel kragt hinten 68 mm aus.

## Einschränkungen

- **Polsterspalt 74 mm bei 0°.** Er folgt aus Drehpunkt unter dem Polster, starrem Sitz und 55°: `(z_Oberkante − z_piv)·sin 55° + Luft`. Kleiner wird er nur mit dünnerem Polster, kleinerem `angle_max` oder Drehpunkt seitlich neben dem Polster.
- **Tip & Roll beladen:** Die Anhebekraft liegt mit 336 N knapp unter dem Richtwert von 350 N, bei `offset_cantilever` mit 394 N darüber. Scheiben vor dem Verfahren entnehmen.
- **`under_casters_50`:** Der Stauraum ist zu niedrig für stehende Scheiben mit d = 230 mm.
- **`slim_flush`:** Nicht mit `dual_side_drawers` kombinierbar, weil es keine Seitenfächer gibt.
- **`dual_side_drawers`:** Die Fächer sind für KH-Stangen von 400 mm zu kurz. Mit `narrow_outrigger` passen nur 6 von 8 Scheiben hinein.

## Offene Messpunkte `[UNVERIFIED]`

Vor dem Zuschnitt am realen Teil messen und in `config.scad` eintragen:

| Teil | Parameter |
|---|---|
| Polster | `h_pad`, `t_pad_board`, `L_back`, `L_seat`, `d_pad_thread` |
| Lochbild Lehne | `back_hole_x0`, `back_hole_dx`, `back_hole_dy` |
| Lochbild Sitz | `seat_hole_dx`, `seat_hole_dy` |
| Hantelscheiben | `plate_d`, `plate_bore`, `plate_t`, `plate_m` |
| KH-Stangen | `bar_l`, `bar_d`, `bar_nut_d`, `bar_m` |
| Rollen | `wheel_d`, `wheel_w`, `wb_wheel_d`, `caster_d`, Lochbilder, Bauhöhe 72 mm |
| Schienen | `slide_w`, `slide_h`, `slide_l`, `end_slide_l`, `end_slide_h` |

Quer- und Sitzträger wandern mit dem Lochbild mit. Längs gleicht das Langloch (`pad_slot_len`) aus. Quer gilt `back_hole_dy ≤ 40` und `seat_hole_dy ≤ 150`, sonst kollidieren Schraubenköpfe mit Leiter, Strebe oder Rail. Bei größerem Lochabstand eigene Einschlagmuttern in die Trägerplatte setzen.

## Montage

1. Rampa-Muffen in Stirnkanten von Stegen, Stirnwänden und Eckstielen setzen, Rampa M8 für die Füße in den Boden.
2. Boden, Stege, Stirnwände und Stiele verschrauben. Rollen- und Traversenschrauben von innen kontern, solange der Deckel fehlt.
3. Leiter am losen Deckel montieren. Kerbleiter: in die Nut stellen, Winkel mit M8 anschrauben. Bolzenleiter: M10x50 von unten eindrehen, mittelfeste Schraubensicherung.
4. Deckel aufsetzen, M6 versenkt verschrauben. **Danach** die Basisrails auflegen, sie verdecken die Stegschrauben.
5. Scharnierböcke an die Rails schrauben (Senkkopf innen), Rails mit Ankerwinkeln durch den Deckel verschrauben.
6. Stützen, Griffrohr und Gewindestange M10 montieren. Füße so einstellen, dass die Stützen spielfrei tragen.
7. Streben mit M12 an die Holme schrauben. Mutter spielfrei, aber drehbar anziehen. Rastbolzen einsetzen und mit DIN 471 sichern.
8. Anschlagzapfen M6 in den Holm drehen (Schraubensicherung) und ins Bogenlangloch einführen. Gleitbuchsen, Anlaufscheiben und Scharnierbolzen M16 montieren.
9. Quer- und Sitzträger, Puffer und Polster montieren. Alle Rasten unbelastet prüfen, danach mit 165 kg statisch belasten.

Rückenlehne hochstellen: Lehne anheben, der Rastbolzen fällt in die nächste Raste. Absenken: Lehne anheben, Strebe von hinten ausheben und mitführen.

## Rechenmodell

`F_design = (85 + 80) kg · 9,81 · 1,3 · 2,0 = 4209 N`. Der Sicherheitsfaktor steckt in der Last, Spannungen werden direkt gegen die Streckgrenze verglichen. Annahmen für die Lehne: 100 % der Hantel 500 mm vom Drehpunkt, 65 % der Körpermasse gleichverteilt (`X_BAR`, `BODY_SHARE` im Skript). Gerechnet wird an Balken- und Stabmodellen von Hand; Ermüdung, FEM und Muffenauszug sind nicht nachgewiesen.
