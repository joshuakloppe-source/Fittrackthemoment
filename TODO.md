# Feedback & Wünsche aus dem Test

Sammelliste für die nächste Runde. Umgesetzt wird, sobald die Testphase abgeschlossen ist.

## Offen

### 1. Letzte Werte einer Übung anzeigen
*Gemeldet am 14.12.2026*

Wenn eine Übung erneut gemacht wird, sieht man nicht, wie viele Sätze, Wiederholungen und kg es beim letzten Mal waren.

**Wunsch:** Beim Hinzufügen bzw. in der Übung die Sätze der letzten Session anzeigen, damit man weiß, woran man anknüpft.

Ideen zur Umsetzung:
- Unter dem Übungsnamen eine Zeile „Letztes Mal (Datum): 10 × 80 kg · 8 × 85 kg · 8 × 85 kg“
- Neue Sätze mit den Werten vom letzten Mal vorbelegen statt mit 10 × 0 kg
- Optional: Hinweis auf Steigerung, z. B. „+5 kg gegenüber letztem Mal“ oder persönlicher Rekord

### 2. Deutlich mehr Übungen zur Auswahl
*Gemeldet am 24.12.2026*

Die Übungsbibliothek hat bisher nur 22 Standardübungen, das ist zu wenig.

**Wunsch:** Viel größere Auswahl an Übungen.

Ideen zur Umsetzung:
- Bibliothek auf ca. 150–200 Übungen erweitern, je Muskelgruppe mit Varianten (Langhantel, Kurzhantel, Kabel, Maschine, Körpergewicht)
- Filter nach Muskelgruppe und Equipment im Übungs-Picker
- Neue Standardübungen auch bei bestehenden Installationen nachladen, ohne eigene Übungen oder bisherige Einträge zu verlieren

### 3. Design überarbeiten
*Gemeldet am 24.12.2026*

Mit dem aktuellen Design (dunkel, Lime/Orange, Space Grotesk) ist der Nutzer noch nicht ganz zufrieden.

**Entscheidung (24.12.2026):** Neues Design passend zum App-Icon in **Schwarz, Weiß und Rot**.

Ideen zur Umsetzung:
- Lime und Orange ersetzen: Schwarz/Weiß als Grundfarben, Rot (wie der Punkt im Logo) als einziger Akzent, z. B. für Buttons, aktive Tabs und wichtige Kennzahlen
- Kraft und Cardio dann nicht mehr über die Farbe unterscheiden, sondern über Icons und Beschriftung (oder Rot vs. Grautöne)
- Kräftige, kantige Schrift passend zum TM-Logo
- **Entschieden (24.12.2026): dunkle Variante** – Hintergrund #0A0A0A, Karten #161616 mit feiner Linie, Text #F5F5F5, Rot #E3121E (Text-Rot #FF4B56)
- Entwurf: Design-Canvas „FitTrack – Design-Entwurf“, Reihe „Version 2 – Schwarz-Weiß-Rot, dunkel“ (Training, Gym-Einheit, Cardio-Detail)
- Details aus dem Entwurf: Überschriften in Archivo Black/ExtraBold mit rotem Schlusspunkt („Training.“). **Der Punkt muss ein echter Kreis sein wie im Logo, kein Satzpunkt aus der Schrift** (der ist in fetten Schriften eckig) → in SwiftUI als `Circle()` hinter dem Text, ca. 0,2 × Schriftgröße, kleinere Eckenradien (8–10 px), Herzfrequenz-Zonen Grau → Rot, schnellster Split in Rot

## Erledigt

- App-Icon (TM-Logo)
- Team-ID und Bundle-ID fest in `project.yml`
