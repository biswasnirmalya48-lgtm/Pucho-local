# Pucho - Local AI Chat App for Mac

![Pucho](pucho-preview.jpg)

Pucho is a macOS chat application that connects to your local Ollama instance. All processing happens on your Mac - no cloud, no internet connection required.

## Requirements

- Mac running macOS 14 or later
- Ollama installed and running
- qwen2.5vl:7b model pulled in Ollama

## Installation

### 1. Install Ollama

Download and install Ollama from https://ollama.com

Or install via Terminal:
```bash
curl -fsSL https://ollama.com/install.sh | sh
```

### 2. Start Ollama

Open Ollama from your Applications folder, or run:
```bash
ollama serve
```

### 3. Pull the Model

Download the AI model:
```bash
ollama pull qwen2.5vl:7b
```

### 4. Build Pucho

In the project directory, run:
```bash
bash build.sh
```

This creates `Pucho.app` in the project folder.

### 5. Install Pucho

To install Pucho to your Applications folder, run:
```bash
pkill -x Pucho 2>/dev/null
rm -rf /Applications/Pucho.app
cp -R Pucho.app /Applications/Pucho.app
touch /Applications/Pucho.app
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f -R -trusted /Applications/Pucho.app 2>/dev/null
open -a /Applications/Pucho.app
```

Alternatively, drag `Pucho.app` to your Applications folder and open it.

## Features

- Chat with AI using local Ollama (qwen2.5vl:7b model)
- Voice input with automatic sending after silence
- Image input (send photos for visual analysis)
- PDF input (send PDFs for analysis)
- Save answers as PDF files
- Chat history stored locally
- Bengali voice input support

## Usage

1. Ensure Ollama is running
2. Open Pucho from Applications
3. Type a message or use the microphone button
4. Wait for the AI response
5. Use the PDF button to save any answer as a PDF file

## Settings

Open settings by clicking the gear icon. You can configure:
- Ollama model selection
- Temperature (response creativity)
- Maximum token count

## Troubleshooting

**Pucho shows "Ollama is off"**
- Start Ollama from Applications
- Or run `ollama serve` in Terminal

**No response from Pucho**
- Verify Ollama is running
- Check the model is available: `ollama list`

**Application fails to open**
- Re-run the installation commands

## Project Structure

```
Pucho/
├── Sources/Pucho/    # Swift source code
├── build.sh          # Build script
├── Package.swift     # Swift package manifest
├── AppIcon.icns      # Application icon
├── pucho-preview.jpg # README preview image
└── README.md         # This file
```

## Building from Source

### Prerequisites

- macOS 14 or later
- Xcode Command Line Tools (install with `xcode-select --install`)
- Swift 5.9 or later

### Build Commands

```bash
# Build the release binary
swift build -c release

# Create the application bundle
bash build.sh
```

## Technology

- Language: Swift 5.9
- User Interface: SwiftUI
- AI Backend: Ollama (local)
- Model: qwen2.5vl:7b

## Privacy

- All data remains on your Mac
- No cloud services or internet connection required
- Chat history stored locally in JSON format
- No data transmitted to any external server

## License

MIT License
