import requests
import base64
import json
import os

def test_api_with_files(api_url, image1_path, image2_path):
    """Test the API with image files"""
    with open(image1_path, 'rb') as img1, open(image2_path, 'rb') as img2:
        files = {
            'image1': img1,
            'image2': img2
        }
        response = requests.post(api_url, files=files)
    
    print("File upload response:")
    print(json.dumps(response.json(), indent=2))
    return response.json()

def test_api_with_base64(api_url, image1_path, image2_path):
    """Test the API with base64 encoded images"""
    # Read and encode images
    with open(image1_path, 'rb') as img1:
        img1_base64 = base64.b64encode(img1.read()).decode('utf-8')
    
    with open(image2_path, 'rb') as img2:
        img2_base64 = base64.b64encode(img2.read()).decode('utf-8')
    
    # Add the data URI prefix
    img1_data = f"data:image/png;base64,{img1_base64}"
    img2_data = f"data:image/png;base64,{img2_base64}"
    
    # Send request
    data = {
        'image1': img1_data,
        'image2': img2_data
    }
    response = requests.post(api_url, data=data)
    
    print("Base64 upload response:")
    print(json.dumps(response.json(), indent=2))
    return response.json()

if __name__ == "__main__":
    api_url = "http://localhost:5001/compare"
    
    # Replace with your actual image paths
    image1_path = "01_069.png"
    image2_path = "02_069.png"
    
    if os.path.exists(image1_path) and os.path.exists(image2_path):
        test_api_with_files(api_url, image1_path, image2_path)
        test_api_with_base64(api_url, image1_path, image2_path)
    else:
        print(f"Error: Test image files not found. Please check the paths: {image1_path}, {image2_path}")
