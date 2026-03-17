# CoreImageEffectCreator

`CoreImageEffectCreator` is a macOS SwiftUI app for exploring Core Image filters on video and interactively editing their input parameters.

## What It Does

- Loads a video file and plays it through an `AVVideoComposition` pipeline.
- Lets you browse Core Image filters by category, search, and filter by capabilities (video/HDR/macOS availability).
- Builds a live parameter editor for each filter (sliders, scalars, vectors, positions, colors, strings, transforms, image inputs, toggles).
- Applies parameter changes in real time while the video is playing.
- Supports optional auto-cycling of time-based filter inputs for transition-style filters.
- Includes a filter audit runner that checks filters for common runtime/default-value issues and writes audit logs/cache.

## Project Structure (High Level)

- `CoreImageEffectCreator/ContentView.swift`: Main app UI shell (video panel + filter browser/editor).
- `CoreImageEffectCreator/Views/FilterPickerView.swift`: Filter list, search, and filter selection behavior.
- `CoreImageEffectCreator/Views/FilterParameterEditorView.swift`: Dynamic parameter UI generation.
- `CoreImageEffectCreator/CICompositionPlayer.swift`: Core Image video composition render pipeline.
- `CoreImageEffectCreator/Model/CIFilterAnalyzer.swift`: Per-filter metadata analysis and input classification.
- `CoreImageEffectCreator/Model/CIFilterAuditRunner.swift`: Background audit pass and cached results.

## Run

1. Open `CoreImageEffectCreator.xcodeproj` in Xcode.
2. Build and run the `CoreImageEffectCreator` scheme.
3. Click **Open Video** and select a movie file.
4. Pick a filter from the list and edit its parameters live.

## Notes

- The app remembers the last opened video path in `UserDefaults`.
- Audit output is written under the app support folder in:
  - `~/Library/Application Support/CoreImageEffectCreator/Audits/`
