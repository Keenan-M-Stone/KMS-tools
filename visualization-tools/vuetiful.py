import sys
import numpy as np
from PIL import Image

# Function to convert grayscale pixel intensity to ASCII character
def pixel_to_ascii(pixel):
    ascii_chars = '@%#*+=-:. '  # ASCII characters used for intensity representation
    num_chars = len(ascii_chars)
    return ascii_chars[pixel * (num_chars - 1) // 255]

# Function to resize the image to fit within the specified number of columns
def resize_image(image, max_columns):
    original_width, original_height = image.size
    aspect_ratio = original_height / float(original_width)
    new_width = min(max_columns, original_width)
    new_height = int(new_width * aspect_ratio)
    resized_image = image.resize((new_width, new_height))
    return resized_image

# Function to display the ASCII representation of the image
def display_ascii_image(image):
    grayscale_image = image.convert('L')
    pixels = np.array(grayscale_image)
    ascii_lines = []
    for row in pixels:
        ascii_line = ''.join(pixel_to_ascii(pixel) for pixel in row)
        ascii_lines.append(ascii_line)
    return '\n'.join(ascii_lines)

def main(max_columns, file_location):
    try:
        # Load the image
        image = Image.open(file_location)

        # Resize the image to fit within the specified number of columns
        resized_image = resize_image(image, max_columns)

        # Display the ASCII representation of the image
        ascii_image = display_ascii_image(resized_image)
        print(ascii_image)
    
    except Exception as e:
        print(f"Error: {e}")
        sys.exit(1)

if __name__ == "__main__":
    if len(sys.argv) != 3:
        print("Usage: python ascii_image.py <max_columns> <file_location>")
        sys.exit(1)

    max_columns = int(sys.argv[1])
    file_location = sys.argv[2]

    main(max_columns, file_location)

