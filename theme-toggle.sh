#!/bin/bash
WALLPAPER_DIR="$HOME/Pictures/wallpaper"

# Get list of wallpapers
wallpapers=($(find "$WALLPAPER_DIR" -type f \( -name "*.png" -o -name "*.jpg" -o -name "*.jpeg" \)))

# Calculate optimal sizes for 1920x1080 screen
SCREEN_WIDTH=1920
SCREEN_HEIGHT=1080

# Safe margins
WINDOW_WIDTH=$((SCREEN_WIDTH * 85 / 100))  # 85% of screen width
WINDOW_HEIGHT=$((SCREEN_HEIGHT * 75 / 100)) # 75% of screen height

# Calculate max icon size for 3 columns with spacing
COLUMNS=4
SPACING=20
PADDING=10
TEXT_HEIGHT=30

# Available width per image = (window_width - spacing - padding) / columns
available_width=$(( (WINDOW_WIDTH - (SPACING * (COLUMNS + 1)) - (PADDING * 2)) / COLUMNS ))
available_height=$(( (WINDOW_HEIGHT - (SPACING * 4) - (PADDING * 2) - TEXT_HEIGHT) / 3 ))

# Use the smaller dimension to keep aspect ratio
MAX_ICON_SIZE=$(( available_width < available_height ? available_width : available_height ))

# Limit maximum size
if [[ $MAX_ICON_SIZE -gt 200 ]]; then
    MAX_ICON_SIZE=200
fi

# Create menu items with large previews
preview_file="/tmp/rofi_wallpapers_grid.txt"
> "$preview_file"

for wp in "${wallpapers[@]}"; do
    name=$(basename "$wp" | sed 's/\.[^.]*$//')  # Remove file extension
    echo -e "$name\x00icon\x1f$wp" >> "$preview_file"
done

# Show rofi with calculated sizes
selected=$(cat "$preview_file" | rofi -dmenu -i -show-icons \
    -theme-str "window {width: ${WINDOW_WIDTH}px; height: ${WINDOW_HEIGHT}px;}" \
    -theme-str "listview {columns: $COLUMNS; lines: 3; spacing: ${SPACING}px;}" \
    -theme-str "element {orientation: vertical; spacing: 5px; padding: ${PADDING}px;}" \
    -theme-str "element-icon {size: $MAX_ICON_SIZE;}" \
    -theme-str 'element-text {font: "JetBrains Mono Nerd Font 10";}' \
    -p "🎨 Select Wallpaper")

if [[ -n "$selected" ]]; then
    # Find the full path of selected wallpaper
    selected_name=$(echo "$selected" | cut -d$'\x1f' -f1)
    wallpaper_path=$(find "$WALLPAPER_DIR" -name "*$selected_name*" \( -name "*.png" -o -name "*.jpg" -o -name "*.jpeg" \) | head -1)
    
    if [[ -n "$wallpaper_path" ]]; then
        echo "Applying theme: $(basename "$wallpaper_path")"
        
        # Apply colors with matugen
        matugen image "$wallpaper_path"
        
        # Set wallpaper with swww
        if command -v swww >/dev/null 2>&1; then
            swww img "$wallpaper_path" --transition-type any
        fi
        
        # Restart waybar
        pkill waybar && waybar &
        
        # Restart dunst to apply new colors
        pkill dunst && dunst &
        
        # Wait a moment for dunst to start
        sleep 0.5        
        # Send notification with new theme colors
        notify-send "Theme Changed" "Applied: $(basename "$wallpaper_path")" -t 3000
    fi
fi
# Cleanup
rm -f "$preview_file" 
