import io
from PIL import Image
import torch
import torchvision.transforms as transforms
from model import TripletNetwork, TripletLoss

transform = transforms.Compose([
    transforms.Grayscale(num_output_channels=1),
    transforms.Resize((270, 650)),
    transforms.ToTensor(),
    transforms.Normalize((0.5,), (0.5,))
])

def load_model(weights_path: str, device: torch.device):
    model = TripletNetwork().to(device)
    model.load_state_dict(torch.load(weights_path, map_location=device))
    model.eval()
    return model

def preprocess_image(file_stream) -> torch.Tensor:
    img = Image.open(io.BytesIO(file_stream)).convert("L")
    img_t = transform(img).unsqueeze(0)
    return img_t