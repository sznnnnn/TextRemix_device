# TextRemix Device · Weather Poetry

A Text Remix group project that turns temperature readings into playful, source-based English poems. A Jupyter notebook prepares and remixes the text; Processing gives the poem a typewriter presentation; an Adafruit four-colour eInk screen displays the finished static frame.

This repository contains the **29 November 2026 demo package** (`v2 261129`). Its main hardware route is **AHT20 → Feather RP2040 ThinkINK → four-colour eInk**.

## Workflow

```text
Source text → clean and split lines → sentiment analysis
            → extract and group words / fragments
            → rule-based remix OR prepared LLM remix
Temperature → select mood → poem → Processing → static eInk frame
```

The creative focus is the remix: keeping traces of the original text while making new combinations. The notebook offers two approaches:

- **Rules:** select vocabulary from the analysed source and combine it with sentence patterns.
- **LLM:** prepare mood-specific prompts and store generated poems for later selection.

The included corpus is from Mabel Powers’ [Stories the Iroquois Tell Their Children](https://www.gutenberg.org/ebooks/22096). Replace `text` in the notebook to explore another source. This package produces three-line poems; it does **not** enforce a 5–7–5 syllable pattern.

## Files

| Path | Purpose |
| --- | --- |
| `notebook/Weather_Poetry_Two_Approaches.ipynb` | Source analysis, two remix approaches and sensor sampling |
| `notebook/requirements.txt` | Python dependencies |
| `notebook/two_approaches_output/` | Example analysis tables, vocabulary, prompts and poem data |
| `processing/WeatherVersions/WeatherVersions.pde` | Typography, typewriter animation and frame export |
| `processing/WeatherVersions/data/thinkink_bridge.py` | USB sensor reading and frame transmission |
| `arduino/WeatherPoetry_ThinkInk/WeatherPoetry_ThinkInk.ino` | AHT20 and eInk firmware |
| [Hardware setup](docs/HARDWARE_SETUP.md) | Detailed wiring, installation and troubleshooting from the supplied package |
| `alternatives/WeatherPoetry_LM35_ESP32_LCD.zip` | Separate alternative prototype; not required for the main route |

## Run the notebook

From the repository root:

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r notebook/requirements.txt
python -m jupyterlab
```

Open `notebook/Weather_Poetry_Two_Approaches.ipynb` and run the cells in order. Initial dependency and language-resource downloads need an internet connection. Keep the hardware sampling call commented out until the board is ready.

Run the notebook on your own computer before using the Processing bridge: it creates `processing_bridge.json` with the correct local Python and output paths. The original virtual environment, NLP cache and machine-specific runtime files are deliberately omitted.

## Run the device demo

1. Upload `arduino/WeatherPoetry_ThinkInk/WeatherPoetry_ThinkInk.ino` using Arduino IDE. The sketch targets **Adafruit Feather RP2040 ThinkINK**, with **Adafruit AHTX0** and **Adafruit EPD** libraries.
2. Test `T` (temperature/humidity JSON) and `D` (display test) in Serial Monitor at **115200 baud**, then close Serial Monitor.
3. Set `serial_port` in `processing/WeatherVersions/data/bridge-config.json` to your board’s port.
4. Run the notebook, then open `processing/WeatherVersions/WeatherVersions.pde` in **Processing 4, Java Mode**.
5. In the notebook’s AHT20 sampling section, run `sample = capture_poem(seed=8)`. Processing reads the resulting `live_poem.json`.
6. Click the Processing window and press **S** to export and transmit a finished frame. Wait for the refresh to finish before sampling or sending again.

Processing controls include **V** for layout, **1–4** for weather graphics and **F** for fonts. Optional font sources are listed in [FONT-SOURCES.md](processing/WeatherVersions/data/fonts/FONT-SOURCES.md); system fonts serve as fallbacks.

The bridge and firmware use **384 × 180**, with white, black, red and yellow. Typewriter and weather animations are computer previews; eInk receives the complete static image. Weather graphics are selected manually, rather than inferred from temperature and humidity.

## Temperature in this package

| Reading | Remix mood |
| --- | --- |
| Below 10°C | `quiet` |
| 10°C to below 20°C | `gentle` |
| 20°C and above | `bright` |

Temperature selects the material’s mood and affects the presentation speed. Changing the seed creates another combination within the selected mood. Humidity is included in the sensor sample.

These are the settings in the supplied package. The newer proposal for indoor demonstrations—room baseline +1°C / +2°C—and the separate source-linked 5–7–5 notebook are **not integrated into this snapshot**.

## Status

The repository is a cleaned copy of the supplied demo package. Software/data checks during import do not establish that the physical device works; follow the hardware test steps with the actual board and screen. Example exports and analysis outputs are included for reference.
