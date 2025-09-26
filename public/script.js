const uploadArea = document.getElementById('uploadArea');
const fileInput = document.getElementById('fileInput');
const uploadStatus = document.getElementById('uploadStatus');
const imageCount = document.getElementById('imageCount');
const imageGrid = document.getElementById('imageGrid');

let isDragging = false;

uploadArea.addEventListener('click', () => {
    fileInput.click();
});

uploadArea.addEventListener('dragover', (e) => {
    e.preventDefault();
    if (!isDragging) {
        isDragging = true;
        uploadArea.classList.add('dragging');
    }
});

uploadArea.addEventListener('dragleave', (e) => {
    e.preventDefault();
    isDragging = false;
    uploadArea.classList.remove('dragging');
});

uploadArea.addEventListener('drop', (e) => {
    e.preventDefault();
    isDragging = false;
    uploadArea.classList.remove('dragging');

    const files = e.dataTransfer.files;
    if (files.length > 0) {
        handleFileUpload(files[0]);
    }
});

fileInput.addEventListener('change', (e) => {
    if (e.target.files.length > 0) {
        handleFileUpload(e.target.files[0]);
    }
});

async function handleFileUpload(file) {
    if (!file.type.startsWith('image/')) {
        showStatus('Please upload an image file', 'error');
        return;
    }

    if (file.size > 5 * 1024 * 1024) {
        showStatus('File too large. Maximum size is 5MB', 'error');
        return;
    }

    const formData = new FormData();
    formData.append('image', file);

    showStatus('Uploading...', 'uploading');

    try {
        const response = await fetch('/upload', {
            method: 'POST',
            body: formData
        });

        const data = await response.json();

        if (response.ok) {
            showStatus('Image uploaded successfully!', 'success');
            fileInput.value = '';
            loadImages();
            updateStats();
        } else {
            showStatus(data.error || 'Upload failed', 'error');
        }
    } catch (error) {
        showStatus('Network error. Please try again', 'error');
        console.error('Upload error:', error);
    }
}

function showStatus(message, type) {
    uploadStatus.textContent = message;
    uploadStatus.className = `upload-status ${type}`;

    if (type !== 'uploading') {
        setTimeout(() => {
            uploadStatus.className = 'upload-status';
            uploadStatus.textContent = '';
        }, 3000);
    }
}

async function loadImages() {
    try {
        const response = await fetch('/images');
        const images = await response.json();

        if (images.length === 0) {
            imageGrid.innerHTML = '<div class="empty-state">No images uploaded yet</div>';
        } else {
            imageGrid.innerHTML = images
                .slice(-12)
                .reverse()
                .map(img => `
                    <div class="image-item">
                        <img src="/images/${img.filename}" alt="Uploaded image">
                        <button class="delete-btn" onclick="deleteImage('${img.filename}')">×</button>
                    </div>
                `).join('');
        }
    } catch (error) {
        console.error('Error loading images:', error);
    }
}

async function deleteImage(filename) {
    if (!confirm('Delete this image?')) return;

    try {
        const response = await fetch(`/images/${filename}`, {
            method: 'DELETE'
        });

        if (response.ok) {
            showStatus('Image deleted', 'success');
            loadImages();
            updateStats();
        } else {
            showStatus('Failed to delete image', 'error');
        }
    } catch (error) {
        showStatus('Network error', 'error');
        console.error('Delete error:', error);
    }
}

async function updateStats() {
    try {
        const response = await fetch('/status');
        const data = await response.json();
        imageCount.textContent = data.imageCount;
    } catch (error) {
        console.error('Error updating stats:', error);
    }
}

loadImages();
updateStats();

setInterval(() => {
    updateStats();
}, 5000);