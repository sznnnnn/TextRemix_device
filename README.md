# What a Day

Final project snapshot uploaded on **9 December 2026**, from the confirmed `What_a_Day_with_video_20261208_160528.zip` package. The code and notebook match that package; the recording is under `media/`.

What a Day remixes source-text phrases into short English poems in response to temperature. A Python notebook analyses the text and prepares the material bank. Processing presents the poem and weather-dot graphics, then sends a completed four-colour image to an eInk display.

## Files

| Path | Purpose |
| --- | --- |
| `notebook/What_a_Day.ipynb` | Main notebook, analysis, three-column material preview and sensor controls |
| `notebook/weather_remix.py` | Phrase extraction and rule-based generation |
| `notebook/output/592f9547a632/` | Saved phrase banks, analysis tables and example poems |
| `processing/WeatherVersions/WeatherVersions.pde` | Computer preview, typography, weather patterns and frame sending |
| `processing/WeatherVersions/data/thinkink_bridge.py` | USB sensor and screen communication |
| `arduino/WhatADay_ThinkInk/WhatADay_ThinkInk.ino` | Feather firmware |
| [Demo recording](media/录屏2026-12-04%2012.35.22.mov) | Recording supplied with the final package; download to play |
| `processing/WeatherVersions/exports/` | Example screen frames and metadata |

## Start locally

From the repository root:

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r notebook/requirements.txt
python -m jupyterlab
```

Open `notebook/What_a_Day.ipynb` and run the cells in order. The first run may download the English POS tagger. The notebook regenerates the machine-specific Processing manifest with your Python executable and output paths.

For the device, use an **Adafruit Feather RP2040 ThinkINK**, **AHT20** sensor and **384 × 180 four-colour eInk** display. Upload the included Arduino sketch with the Adafruit AHTX0 and Adafruit EPD libraries installed. Set your actual USB port in `processing/WeatherVersions/data/bridge-config.json`. Close Arduino Serial Monitor before sampling.

Open `processing/WeatherVersions/WeatherVersions.pde` in Processing 4 Java Mode and run it. The preview can use the saved source bank without a connected sensor. To use live readings, set or calibrate the room baseline in the notebook, then run the sampling controls.

The notebook contains a manually entered **25.7°C** baseline. Replace it with the value for your display location; it is not a new measurement. Continuous sampling is commented out by default.

## Text generation

The source is Mabel Powers’ [Stories the Iroquois Tell Their Children](https://www.gutenberg.org/ebooks/22096). The notebook uses VADER for sentiment analysis and NLTK for phrase extraction. The current phrase generator labels material using creative cue words, then combines intact source phrases and occasional transferred actions into two to five lines. The material preview separates original phrases, generated transfers and shared / untagged entries.

This final package contains the **rule-based workflow**. Earlier project versions also explored an LLM workflow; this notebook does not include an LLM prompt or poem bank. This supplied snapshot retains its random line-ending punctuation. It is not the earlier punctuation-free repository revision.

## Temperature and presentation

| Temperature relative to room baseline T₀ | Text mood | Automatic pattern |
| --- | --- | --- |
| At or below T₀ − 1°C | quiet | Snow |
| Above T₀ − 1°C and below T₀ + 1°C | quiet | Cloud |
| From T₀ + 1°C to below T₀ + 2°C | gentle | Rain |
| At least T₀ + 2°C | bright | Sun |

The patterns are artistic mappings, not measurements of actual rain or snow. Humidity readings are displayed and influence cloud texture; this snapshot selects automatic pattern types using temperature.

Processing shows typewriter animation on the computer. The eInk screen receives a completed static frame in white, black, red and yellow.

| Key | Action |
| --- | --- |
| Space | Remix the preview poem |
| S | Select and send another poem |
| Enter | Send the current frame |
| F | Change font |
| V | Change layout |
| 1–4 | Hold a selected weather pattern |
| 0 | Restore automatic patterns |

Optional fonts and sources are listed in `processing/WeatherVersions/data/fonts/FONT-SOURCES.md`; system fonts provide fallbacks.

## Verification and earlier material

The notebook was executed locally on 8 December and its saved outputs are included. The latest edit added only the material-bank preview; it did not change the generation logic. Hardware operation was not retested for this upload.

Earlier versions remain in Git history. Files under `docs/` and `alternatives/` describe earlier development and are retained for reference; use the paths and steps above for this final package.
