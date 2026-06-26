import os
from pathlib import Path

import cloudinary
import cloudinary.uploader


def cloudinary_enabled() -> bool:
    return bool(
        os.getenv("CLOUDINARY_URL")
        or (
            os.getenv("CLOUDINARY_CLOUD_NAME")
            and os.getenv("CLOUDINARY_API_KEY")
            and os.getenv("CLOUDINARY_API_SECRET")
        )
    )


def upload_file(file_path: str, folder: str, public_id: str | None = None) -> str:
    if not cloudinary_enabled():
        return file_path

    if not os.getenv("CLOUDINARY_URL"):
        cloudinary.config(
            cloud_name=os.getenv("CLOUDINARY_CLOUD_NAME"),
            api_key=os.getenv("CLOUDINARY_API_KEY"),
            api_secret=os.getenv("CLOUDINARY_API_SECRET"),
            secure=True,
        )

    path = Path(file_path)
    upload_public_id = public_id or path.stem
    result = cloudinary.uploader.upload(
        file_path,
        folder=folder,
        public_id=upload_public_id,
        resource_type="auto",
        overwrite=True,
    )
    return result["secure_url"]
