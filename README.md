# TextRemix Device · Weather Poetry

**Project version `v4_261130` · 30 November 2026**

A Text Remix group project that turns temperature readings into playful, source-based English poems. A Jupyter notebook prepares and remixes the text; Processing gives the poem a typewriter presentation; an Adafruit four-colour eInk screen displays the finished static frame.

The main hardware route is **AHT20 → Feather RP2040 ThinkINK → four-colour eInk**. The default Processing layout is **POEM SHEET**.

## Workflow

```text
Source text → clean and split lines → sentiment analysis
            → group source-linked phrases and actions
Temperature relative to T₀ → select mood → remix a poem
Temperature → select weather dots
Poem and weather dots → Processing → static eInk frame
```

The creative focus is the remix: keeping traces of the original text while making new combinations. The notebook offers two approaches:

- **Rules** recombine phrases from the analysed source and retain their original line numbers.
- **LLM** uses mood-specific prompts to prepare a bank of poems for later selection.

Each remix uses 2–5 lines. Change `text` in the notebook to explore another corpus. The example corpus comes from Mabel Powers’ *Stories the Iroquois Tell Their Children*. [Project Gutenberg](https://www.gutenberg.org/ebooks/22096)

## Files

| Path | Purpose |
| --- | --- |
| `notebook/Weather_Poetry_Two_Approaches.ipynb` | Source analysis, two remix approaches and sensor sampling |
| `notebook/weather_remix.py` | Room-relative temperature profile and source-linked phrase remix |
| `notebook/requirements.txt` | Python dependencies |
| `notebook/two_approaches_output/` | Example analysis tables, vocabulary, prompts and poem data |
| `processing/WeatherVersions/WeatherVersions.pde` | Typography, typewriter animation and frame export |
| `processing/WeatherVersions/data/thinkink_bridge.py` | USB sensor reading and frame transmission |
| `arduino/WeatherPoetry_ThinkInk/WeatherPoetry_ThinkInk.ino` | AHT20 and eInk firmware |
| [Hardware setup](docs/HARDWARE_SETUP.md) | Wiring, installation and troubleshooting |
| [Project reflection](docs/WeatherPoetry_Reflection.md) | Design decisions, tests and project timeline |
| `alternatives/WeatherPoetry_LM35_ESP32_LCD.zip` | Separate alternative prototype; not required for the main route |

## Run the notebook

From the repository root:

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r notebook/requirements.txt
python -m jupyterlab
```

Open `notebook/Weather_Poetry_Two_Approaches.ipynb` and run the cells in order. Initial dependency and language-resource downloads need an internet connection. Keep the manual sampling call commented out during setup. With no saved room baseline, the automatic sampling cell waits for calibration.

Run the notebook on your own computer before using the Processing bridge: it creates `processing_bridge.json` with the correct local Python and output paths. The original virtual environment, NLP cache and machine-specific runtime files are deliberately omitted.

## Run the device demo

1. Upload `arduino/WeatherPoetry_ThinkInk/WeatherPoetry_ThinkInk.ino` using Arduino IDE. The sketch targets **Adafruit Feather RP2040 ThinkINK**, with **Adafruit AHTX0** and **Adafruit EPD** libraries.
2. Test `T` (temperature/humidity JSON) and `D` (display test) in Serial Monitor at **115200 baud**, then close Serial Monitor.
3. Set `serial_port` in `processing/WeatherVersions/data/bridge-config.json` to your board’s port.
4. Run the notebook, then open `processing/WeatherVersions/WeatherVersions.pde` in **Processing 4, Java Mode**.
5. Let the sensor settle at the display location. In the notebook’s room baseline cell, run `room_baseline_c = calibrate_room_temperature()`. It saves the median of five readings as T₀.
6. Run `start_auto_weather()` in the Notebook once T₀ is set. The sampler checks temperature about every three seconds. Two readings in a new group generate a new poem and Processing sends its finished frame to eInk.
7. Focus the Processing window and press **S** whenever you want a new poem from the current temperature group on the eInk screen. If a refresh is underway, Processing sends the latest queued frame when it finishes.

In Processing, **1–4** holds a clear, cloud, rain or snow pattern until **0** restores automatic selection. **Space** remixes the preview poem, **F** switches fonts and **V** changes layouts. **Enter** sends the current combination and **S** picks and sends another poem. System fonts serve as fallbacks. [Optional font sources](processing/WeatherVersions/data/fonts/FONT-SOURCES.md)

POEM SHEET sets the poem inside the weather dots with a staggered second line when space permits. A red underline marks an action moved from another part of the source. Sourced poems show the work and excerpt line number at the lower left. Rule-based remixes randomly add a comma, full stop, question mark or exclamation mark at the ends of selected lines. The eInk display receives the complete **384 × 180** frame in white, black, red and yellow.

## Temperature and weather

| Reading | Remix mood |
| --- | --- |
| Below T₀ + 1°C | `quiet` |
| At least T₀ + 1°C and below T₀ + 2°C | `gentle` |
| T₀ + 2°C and above | `bright` |

Temperature selects the material’s mood and affects the typewriter speed. The automatic pattern is snow at or below T₀ − 1°C, cloud for the remaining quiet readings, rain for gentle and clear for bright.

## Status

The example analyses and exports document the demo. Follow the hardware setup to test a board and display on your own machine.
