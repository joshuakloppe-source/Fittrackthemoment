# FitTrack

Eigene iOS-App für Gym, Fußball, Joggen, Radfahren & mehr – mit Volumen pro Muskelgruppe und Apple-Watch-Import.

## Funktionen

- **Trainingseinheiten** für Gym/Kraft, Fußball, Joggen, Radfahren, Schwimmen, Wandern und Sonstiges
  (neue Sportarten: `Models/ActivityType.swift` erweitern).
- **Gym-Tracking**: Übungen → Sätze mit Wiederholungen × kg. Ein neuer Satz übernimmt die Werte des letzten.
  Übungen gehen auch beim Fußball (z. B. Athletik-Block) und bei „Sonstiges“.
- **Volumen pro Muskelgruppe** (Wiederholungen × kg), pro Einheit und als Diagramm über 7/30/90 Tage/gesamt.
  Optional zählen Hilfsmuskeln zu 50 % mit (Schalter im Tab „Volumen“).
- **Übungsbibliothek** mit 22 Standardübungen (Haupt- und Hilfsmuskeln) plus eigene Übungen.
- **Apple Watch / Apple Health**: Workouts (Laufen, Radfahren, Fußball, Schwimmen, Wandern, Kraft) mit
  Dauer, Distanz, aktiven Kalorien und Ø Herzfrequenz importieren. Doppelte Importe sind ausgeschlossen.
- **Cardio-Detail**: GPS-Route auf der Karte, Kennzahlen (Distanz, Zeit, Pace bzw. km/h, Puls, Kalorien, Höhenmeter),
  Pace pro Kilometer mit „Negativ-Split“-Hinweis, Herzfrequenz-Zonen (aus dem einstellbaren Maximalpuls) und
  Vergleich mit der letzten Einheit derselben Sportart.

## Design

Dunkles Theme aus dem Design-Entwurf (`Views/Theme.swift`): Lime `#C8F04A` = Kraft/Volumen, Orange `#FF9F5A` = Cardio,
Überschriften und Kennzahlen in Space Grotesk Bold (`Resources/Fonts`, SIL Open Font License), Text in SF Pro.

## Technik

SwiftUI · SwiftData (lokale Speicherung) · Swift Charts · HealthKit · iOS 17+

```
FitTrack/
  Models/     MuscleGroup, ActivityType, SwiftData-Modelle (TrainingSession → ExerciseLog → SetLog, Exercise)
  Services/   VolumeCalculator, WorkoutAnalysis (Splits/Zonen), HealthKitManager, SeedData
  Views/      Theme, Training, Session-Editor, Cardio-Detail, Volumen, Apple Watch, Übungen
  Resources/  Space-Grotesk-Schrift
FitTrackTests/ Tests für Volumen, Splits und Herzfrequenz-Zonen
```

## Auf dem Mac starten

Du brauchst einen Mac mit Xcode 15 oder neuer.

```bash
brew install xcodegen
cd FitTrack
xcodegen            # erzeugt FitTrack.xcodeproj aus project.yml
open FitTrack.xcodeproj
```

1. In Xcode beim Target *FitTrack* → *Signing & Capabilities* dein Team auswählen
   (eine kostenlose Apple-ID reicht für dein eigenes iPhone) und die Bundle-ID ändern (z. B. `de.deinname.fittrack`).
2. Die HealthKit-Berechtigung ist schon eingetragen (`FitTrack.entitlements`).
3. Auf dem **echten iPhone** starten: Der Simulator hat keine Apple-Watch-Daten.

## So kommen die Apple-Watch-Daten rein

Trainiere auf der Watch mit der Workout-App (oder Strava, Nike Run Club …). Die Watch synchronisiert mit Apple Health,
und im Tab **Apple Watch** holt FitTrack die Workouts ab. Eine eigene watchOS-App ist dafür nicht nötig.

## Nächste Ideen

- watchOS-Companion-App: Sätze direkt an der Watch abhaken, Live-Herzfrequenz im Gym
- Volumen-Verlauf pro Muskelgruppe über Wochen (Liniendiagramm), persönliche Rekorde / 1RM-Schätzung
- Gym-Einheiten als Krafttraining in Apple Health zurückschreiben
- iCloud-Sync (SwiftData + CloudKit), CSV-Export
