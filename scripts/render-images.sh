#!/bin/bash

# Image Renderer Pipeline Script
# Converts PlantUML and Mermaid diagrams to various image formats

set -e

INPUT_PATH=${INPUT_INPUT_PATH:-"/workspace/docs/diagrams"}
OUTPUT_PATH=${INPUT_OUTPUT_DIR:-"/workspace/docs/images"}
OUTPUT_FORMATS=${INPUT_OUTPUT_FORMATS:-"png,svg"}
PLANTUML_JAR=${INPUT_PLANTUML_JAR:-"/opt/plantuml/plantuml.jar"}
MERMAID_CLI=${INPUT_MERMAID_CLI:-"mmdc"}
DPI=${INPUT_DPI:-"300"}
THEME=${INPUT_THEME:-"default"}
MAX_WIDTH=${INPUT_MAX_WIDTH:-"4096"}
BACKGROUND_COLOR=${INPUT_BACKGROUND_COLOR:-"white"}

echo "🎨 Starting image rendering pipeline..."
echo "Input path: $INPUT_PATH"
echo "Output path: $OUTPUT_PATH"
echo "Output formats: $OUTPUT_FORMATS"
echo "DPI: $DPI"
echo "Theme: $THEME"
echo "Max width: $MAX_WIDTH"
echo "Background color: $BACKGROUND_COLOR"

# Create output directory structure
mkdir -p "$OUTPUT_PATH"
mkdir -p "$OUTPUT_PATH/plantuml"
mkdir -p "$OUTPUT_PATH/mermaid"
mkdir -p "$OUTPUT_PATH/thumbnails"

# Function to check dependencies
check_dependencies() {
    echo "🔍 Checking dependencies..."
    
    local missing_deps=()
    
    # Check Java for PlantUML
    if ! command -v java >/dev/null 2>&1; then
        missing_deps+=("java")
    fi
    
    # Check PlantUML JAR
    if [ ! -f "$PLANTUML_JAR" ]; then
        echo "⚠️ PlantUML JAR not found at $PLANTUML_JAR"
        # Try to find it in common locations
        for jar_path in "/usr/share/plantuml/plantuml.jar" "/opt/plantuml.jar" "./plantuml.jar"; do
            if [ -f "$jar_path" ]; then
                echo "✅ Found PlantUML JAR at $jar_path"
                PLANTUML_JAR="$jar_path"
                break
            fi
        done
        
        if [ ! -f "$PLANTUML_JAR" ]; then
            missing_deps+=("plantuml")
        fi
    fi
    
    # Check Mermaid CLI
    if ! command -v "$MERMAID_CLI" >/dev/null 2>&1; then
        echo "⚠️ Mermaid CLI not found. Trying to install..."
        if command -v npm >/dev/null 2>&1; then
            npm install -g @mermaid-js/mermaid-cli || missing_deps+=("mermaid-cli")
        else
            missing_deps+=("mermaid-cli")
        fi
    fi
    
    # Check ImageMagick for image processing
    if ! command -v convert >/dev/null 2>&1; then
        missing_deps+=("imagemagick")
    fi
    
    # Check Inkscape for SVG processing
    if ! command -v inkscape >/dev/null 2>&1; then
        echo "⚠️ Inkscape not found. SVG processing may be limited."
    fi
    
    if [ ${#missing_deps[@]} -gt 0 ]; then
        echo "❌ Missing dependencies: ${missing_deps[*]}"
        echo "Please install the missing dependencies and try again."
        exit 1
    fi
    
    echo "✅ All dependencies available"
}

# Function to render PlantUML diagrams
render_plantuml() {
    local puml_files=()
    
    echo "🎨 Rendering PlantUML diagrams..."
    
    # Find all .puml files
    while IFS= read -r -d '' file; do
        puml_files+=("$file")
    done < <(find "$INPUT_PATH" -name "*.puml" -type f -print0)
    
    if [ ${#puml_files[@]} -eq 0 ]; then
        echo "ℹ️ No PlantUML files found"
        return 0
    fi
    
    for puml_file in "${puml_files[@]}"; do
        if [ -f "$puml_file" ]; then
            local filename=$(basename "$puml_file" .puml)
            local relative_path=$(realpath --relative-to="$INPUT_PATH" "$puml_file")
            local output_dir="$OUTPUT_PATH/plantuml/$(dirname "$relative_path")"
            
            mkdir -p "$output_dir"
            
            echo "  📄 Processing: $relative_path"
            
            # Render to different formats
            IFS=',' read -ra formats <<< "$OUTPUT_FORMATS"
            for format in "${formats[@]}"; do
                format=$(echo "$format" | tr '[:upper:]' '[:lower:]' | xargs)
                
                case "$format" in
                    "png")
                        java -jar "$PLANTUML_JAR" \
                            -t png \
                            -charset UTF-8 \
                            -Djava.awt.headless=true \
                            -DPLANTUML_LIMIT_SIZE=8192 \
                            -o "$output_dir" \
                            "$puml_file" 2>/dev/null || {
                                echo "    ❌ Failed to render PNG for $filename"
                                continue
                            }
                        
                        # Optimize PNG if ImageMagick is available
                        if command -v convert >/dev/null 2>&1; then
                            local png_file="$output_dir/$filename.png"
                            if [ -f "$png_file" ]; then
                                convert "$png_file" \
                                    -background "$BACKGROUND_COLOR" \
                                    -flatten \
                                    -density "$DPI" \
                                    -resize "${MAX_WIDTH}x${MAX_WIDTH}>" \
                                    -quality 90 \
                                    "$png_file.optimized" 2>/dev/null && \
                                mv "$png_file.optimized" "$png_file"
                            fi
                        fi
                        ;;
                        
                    "svg")
                        java -jar "$PLANTUML_JAR" \
                            -t svg \
                            -charset UTF-8 \
                            -Djava.awt.headless=true \
                            -o "$output_dir" \
                            "$puml_file" 2>/dev/null || {
                                echo "    ❌ Failed to render SVG for $filename"
                                continue
                            }
                        ;;
                        
                    "pdf")
                        # Convert SVG to PDF if Inkscape is available
                        if command -v inkscape >/dev/null 2>&1; then
                            # First generate SVG
                            java -jar "$PLANTUML_JAR" \
                                -t svg \
                                -charset UTF-8 \
                                -Djava.awt.headless=true \
                                -o "$output_dir" \
                                "$puml_file" 2>/dev/null && \
                            inkscape \
                                --export-type=pdf \
                                --export-filename="$output_dir/$filename.pdf" \
                                "$output_dir/$filename.svg" 2>/dev/null || {
                                    echo "    ❌ Failed to render PDF for $filename"
                                    continue
                                }
                        else
                            echo "    ⚠️ Inkscape not available for PDF rendering"
                        fi
                        ;;
                        
                    *)
                        echo "    ⚠️ Unsupported format: $format"
                        ;;
                esac
            done
            
            # Generate thumbnail
            generate_thumbnail "$puml_file" "$filename" "plantuml"
        fi
    done
    
    echo "✅ PlantUML rendering completed"
}

# Function to render Mermaid diagrams
render_mermaid() {
    local mmd_files=()
    
    echo "🎨 Rendering Mermaid diagrams..."
    
    # Find all .mmd files
    while IFS= read -r -d '' file; do
        mmd_files+=("$file")
    done < <(find "$INPUT_PATH" -name "*.mmd" -type f -print0)
    
    if [ ${#mmd_files[@]} -eq 0 ]; then
        echo "ℹ️ No Mermaid files found"
        return 0
    fi
    
    for mmd_file in "${mmd_files[@]}"; do
        if [ -f "$mmd_file" ]; then
            local filename=$(basename "$mmd_file" .mmd)
            local relative_path=$(realpath --relative-to="$INPUT_PATH" "$mmd_file")
            local output_dir="$OUTPUT_PATH/mermaid/$(dirname "$relative_path")"
            
            mkdir -p "$output_dir"
            
            echo "  📄 Processing: $relative_path"
            
            # Configure Mermaid
            local config_file="/tmp/mermaid-config-$$.json"
            cat > "$config_file" << EOF
{
  "theme": "$THEME",
  "width": $MAX_WIDTH,
  "height": 2000,
  "backgroundColor": "$BACKGROUND_COLOR"
}
EOF
            
            # Render to different formats
            IFS=',' read -ra formats <<< "$OUTPUT_FORMATS"
            for format in "${formats[@]}"; do
                format=$(echo "$format" | tr '[:upper:]' '[:lower:]' | xargs)
                
                case "$format" in
                    "png")
                        "$MERMAID_CLI" \
                            -i "$mmd_file" \
                            -o "$output_dir/$filename.png" \
                            -t png \
                            -b "$BACKGROUND_COLOR" \
                            -w "$MAX_WIDTH" \
                            --configFile "$config_file" 2>/dev/null || {
                                echo "    ❌ Failed to render PNG for $filename"
                                continue
                            }
                        ;;
                        
                    "svg")
                        "$MERMAID_CLI" \
                            -i "$mmd_file" \
                            -o "$output_dir/$filename.svg" \
                            -t svg \
                            -b "$BACKGROUND_COLOR" \
                            -w "$MAX_WIDTH" \
                            --configFile "$config_file" 2>/dev/null || {
                                echo "    ❌ Failed to render SVG for $filename"
                                continue
                            }
                        ;;
                        
                    "pdf")
                        "$MERMAID_CLI" \
                            -i "$mmd_file" \
                            -o "$output_dir/$filename.pdf" \
                            -t pdf \
                            -b "$BACKGROUND_COLOR" \
                            -w "$MAX_WIDTH" \
                            --configFile "$config_file" 2>/dev/null || {
                                echo "    ❌ Failed to render PDF for $filename"
                                continue
                            }
                        ;;
                        
                    *)
                        echo "    ⚠️ Unsupported format: $format"
                        ;;
                esac
            done
            
            # Clean up config file
            rm -f "$config_file"
            
            # Generate thumbnail
            generate_thumbnail "$mmd_file" "$filename" "mermaid"
        fi
    done
    
    echo "✅ Mermaid rendering completed"
}

# Function to generate thumbnails
generate_thumbnail() {
    local source_file="$1"
    local filename="$2"
    local type="$3"
    
    if ! command -v convert >/dev/null 2>&1; then
        return 0
    fi
    
    local output_dir="$OUTPUT_PATH/$type"
    local thumbnail_file="$OUTPUT_PATH/thumbnails/${filename}_thumb.png"
    
    # Try to create thumbnail from PNG output
    local png_file="$output_dir/$filename.png"
    if [ -f "$png_file" ]; then
        convert "$png_file" \
            -resize 300x300> \
            -background "$BACKGROUND_COLOR" \
            -gravity center \
            -extent 300x300 \
            "$thumbnail_file" 2>/dev/null || {
                echo "    ⚠️ Failed to generate thumbnail for $filename"
            }
    fi
}

# Function to optimize images
optimize_images() {
    echo "🔧 Optimizing images..."
    
    if ! command -v convert >/dev/null 2>&1; then
        echo "ℹ️ ImageMagick not available for optimization"
        return 0
    fi
    
    # Optimize PNG files
    while IFS= read -r -d '' png_file; do
        if [ -f "$png_file" ]; then
            echo "  🔧 Optimizing: $(basename "$png_file")"
            
            # Create optimized version
            convert "$png_file" \
                -strip \
                -interlace Plane \
                -gaussian-blur 0.05 \
                -quality 85 \
                "${png_file}.optimized" 2>/dev/null && \
            mv "${png_file}.optimized" "$png_file"
        fi
    done < <(find "$OUTPUT_PATH" -name "*.png" -type f -not -path "*/thumbnails/*" -print0)
    
    echo "✅ Image optimization completed"
}

# Function to generate image gallery
generate_gallery() {
    echo "📚 Generating image gallery..."
    
    local gallery_file="$OUTPUT_PATH/gallery.html"
    
    cat > "$gallery_file" << EOF
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Diagram Gallery</title>
    <style>
        body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            margin: 0;
            padding: 20px;
            background-color: #f5f5f5;
        }
        .header {
            text-align: center;
            margin-bottom: 30px;
        }
        .gallery {
            display: grid;
            grid-template-columns: repeat(auto-fill, minmax(300px, 1fr));
            gap: 20px;
            max-width: 1200px;
            margin: 0 auto;
        }
        .diagram-card {
            background: white;
            border-radius: 8px;
            padding: 15px;
            box-shadow: 0 2px 10px rgba(0,0,0,0.1);
            transition: transform 0.2s;
        }
        .diagram-card:hover {
            transform: translateY(-5px);
        }
        .diagram-title {
            font-size: 18px;
            font-weight: bold;
            margin-bottom: 10px;
            color: #333;
        }
        .diagram-thumbnail {
            width: 100%;
            height: 200px;
            object-fit: contain;
            border: 1px solid #ddd;
            border-radius: 4px;
            margin-bottom: 10px;
        }
        .diagram-formats {
            display: flex;
            gap: 10px;
            flex-wrap: wrap;
        }
        .format-link {
            padding: 5px 10px;
            background-color: #007acc;
            color: white;
            text-decoration: none;
            border-radius: 4px;
            font-size: 12px;
        }
        .format-link:hover {
            background-color: #005a9e;
        }
        .stats {
            background: white;
            padding: 20px;
            border-radius: 8px;
            margin-bottom: 30px;
            text-align: center;
            box-shadow: 0 2px 10px rgba(0,0,0,0.1);
        }
    </style>
</head>
<body>
    <div class="header">
        <h1>📊 Diagram Gallery</h1>
        <p>Generated on $(date -u)</p>
    </div>
    
    <div class="stats">
        <h3>📈 Statistics</h3>
EOF

    # Add statistics
    local total_diagrams=$(find "$OUTPUT_PATH" -name "*.png" -type f -not -path "*/thumbnails/*" | wc -l)
    local plantuml_count=$(find "$OUTPUT_PATH/plantuml" -name "*.png" -type f 2>/dev/null | wc -l)
    local mermaid_count=$(find "$OUTPUT_PATH/mermaid" -name "*.png" -type f 2>/dev/null | wc -l)
    
    cat >> "$gallery_file" << EOF
        <p><strong>Total Diagrams:</strong> $total_diagrams</p>
        <p><strong>PlantUML Diagrams:</strong> $plantuml_count</p>
        <p><strong>Mermaid Diagrams:</strong> $mermaid_count</p>
        <p><strong>Formats:</strong> $OUTPUT_FORMATS</p>
    </div>
    
    <div class="gallery">
EOF

    # Add PlantUML diagrams
    while IFS= read -r -d '' png_file; do
        if [ -f "$png_file" ]; then
            local filename=$(basename "$png_file" .png)
            local relative_path=$(realpath --relative-to="$OUTPUT_PATH" "$png_file")
            local thumbnail="thumbnails/${filename}_thumb.png"
            
            if [ ! -f "$OUTPUT_PATH/$thumbnail" ]; then
                thumbnail="$relative_path"
            fi
            
            cat >> "$gallery_file" << EOF
        <div class="diagram-card">
            <div class="diagram-title">$filename</div>
            <img src="$thumbnail" alt="$filename" class="diagram-thumbnail" onclick="window.open('$relative_path', '_blank')">
            <div class="diagram-formats">
EOF

            # Find available formats for this diagram
            local base_path=$(dirname "$png_file")/$(basename "$png_file" .png)
            
            if [ -f "$base_path.png" ]; then
                echo "                <a href=\"$relative_path\" class=\"format-link\" target=\"_blank\">PNG</a>" >> "$gallery_file"
            fi
            
            if [ -f "$base_path.svg" ]; then
                local svg_relative=$(realpath --relative-to="$OUTPUT_PATH" "$base_path.svg")
                echo "                <a href=\"$svg_relative\" class=\"format-link\" target=\"_blank\">SVG</a>" >> "$gallery_file"
            fi
            
            if [ -f "$base_path.pdf" ]; then
                local pdf_relative=$(realpath --relative-to="$OUTPUT_PATH" "$base_path.pdf")
                echo "                <a href=\"$pdf_relative\" class=\"format-link\" target=\"_blank\">PDF</a>" >> "$gallery_file"
            fi
            
            cat >> "$gallery_file" << EOF
            </div>
        </div>
EOF
        fi
    done < <(find "$OUTPUT_PATH" -name "*.png" -type f -not -path "*/thumbnails/*" -print0)
    
    cat >> "$gallery_file" << EOF
    </div>
    
    <script>
        // Add lightbox functionality
        document.querySelectorAll('.diagram-thumbnail').forEach(img => {
            img.style.cursor = 'pointer';
        });
    </script>
</body>
</html>
EOF

    echo "✅ Image gallery generated: $gallery_file"
}

# Function to create index
create_index() {
    echo "📝 Creating index files..."
    
    # Markdown index
    cat > "$OUTPUT_PATH/README.md" << EOF
# Diagram Images

Generated on: $(date -u)

## Available Diagrams

EOF

    # PlantUML diagrams
    if [ -d "$OUTPUT_PATH/plantuml" ]; then
        echo "### PlantUML Diagrams" >> "$OUTPUT_PATH/README.md"
        echo "" >> "$OUTPUT_PATH/README.md"
        
        while IFS= read -r -d '' png_file; do
            if [ -f "$png_file" ]; then
                local filename=$(basename "$png_file" .png)
                local relative_path=$(realpath --relative-to="$OUTPUT_PATH" "$png_file")
                echo "- **$filename** - [PNG]($relative_path)" >> "$OUTPUT_PATH/README.md"
                
                # Add other formats if available
                local base_path=$(dirname "$png_file")/$(basename "$png_file" .png)
                if [ -f "$base_path.svg" ]; then
                    local svg_relative=$(realpath --relative-to="$OUTPUT_PATH" "$base_path.svg")
                    echo "  | [SVG]($svg_relative)" >> "$OUTPUT_PATH/README.md"
                fi
                if [ -f "$base_path.pdf" ]; then
                    local pdf_relative=$(realpath --relative-to="$OUTPUT_PATH" "$base_path.pdf")
                    echo "  | [PDF]($pdf_relative)" >> "$OUTPUT_PATH/README.md"
                fi
            fi
        done < <(find "$OUTPUT_PATH/plantuml" -name "*.png" -type f -print0)
        
        echo "" >> "$OUTPUT_PATH/README.md"
    fi
    
    # Mermaid diagrams
    if [ -d "$OUTPUT_PATH/mermaid" ]; then
        echo "### Mermaid Diagrams" >> "$OUTPUT_PATH/README.md"
        echo "" >> "$OUTPUT_PATH/README.md"
        
        while IFS= read -r -d '' png_file; do
            if [ -f "$png_file" ]; then
                local filename=$(basename "$png_file" .png)
                local relative_path=$(realpath --relative-to="$OUTPUT_PATH" "$png_file")
                echo "- **$filename** - [PNG]($relative_path)" >> "$OUTPUT_PATH/README.md"
                
                # Add other formats if available
                local base_path=$(dirname "$png_file")/$(basename "$png_file" .png)
                if [ -f "$base_path.svg" ]; then
                    local svg_relative=$(realpath --relative-to="$OUTPUT_PATH" "$base_path.svg")
                    echo "  | [SVG]($svg_relative)" >> "$OUTPUT_PATH/README.md"
                fi
                if [ -f "$base_path.pdf" ]; then
                    local pdf_relative=$(realpath --relative-to="$OUTPUT_PATH" "$base_path.pdf")
                    echo "  | [PDF]($pdf_relative)" >> "$OUTPUT_PATH/README.md"
                fi
            fi
        done < <(find "$OUTPUT_PATH/mermaid" -name "*.png" -type f -print0)
        
        echo "" >> "$OUTPUT_PATH/README.md"
    fi
    
    # Configuration info
    cat >> "$OUTPUT_PATH/README.md" << EOF
## Configuration

- **Output Formats**: $OUTPUT_FORMATS
- **DPI**: $DPI
- **Theme**: $THEME
- **Max Width**: ${MAX_WIDTH}px
- **Background**: $BACKGROUND_COLOR

## Statistics

- **Total Images**: $(find "$OUTPUT_PATH" -name "*.png" -o -name "*.svg" -o -name "*.pdf" | grep -v thumbnails | wc -l)
- **Thumbnails**: $(find "$OUTPUT_PATH/thumbnails" -name "*.png" 2>/dev/null | wc -l)
- **PlantUML**: $(find "$OUTPUT_PATH/plantuml" -name "*.png" 2>/dev/null | wc -l)
- **Mermaid**: $(find "$OUTPUT_PATH/mermaid" -name "*.png" 2>/dev/null | wc -l)

## Gallery

View all diagrams in the [interactive gallery](gallery.html).
EOF

    echo "✅ Index files created"
}

# Main execution
echo "🚀 Starting image rendering pipeline..."

# Check dependencies
check_dependencies

# Render diagrams
render_plantuml
render_mermaid

# Optimize images
optimize_images

# Generate gallery and index
generate_gallery
create_index

echo ""
echo "✅ Image rendering pipeline completed successfully!"
echo "📁 Output directory: $OUTPUT_PATH"
echo "🖼️ Total images generated: $(find "$OUTPUT_PATH" -name "*.png" -o -name "*.svg" -o -name "*.pdf" | grep -v thumbnails | wc -l)"
echo "📱 Thumbnails created: $(find "$OUTPUT_PATH/thumbnails" -name "*.png" 2>/dev/null | wc -l)"
echo "🌐 Gallery available at: $OUTPUT_PATH/gallery.html"
