# Docker Hub Publishing Setup

## Prerequisites

Before the Docker image can be published to Docker Hub, you need to set up secrets in your GitHub repository.

## Step 1: Create Docker Hub Access Token

1. **Log in to Docker Hub**: https://hub.docker.com/
2. **Go to Account Settings** → **Security** → **Access Tokens**
3. **Create New Access Token**:
   - Description: `GitHub Actions - Chart Generator`
   - Permissions: `Read, Write, Delete`
4. **Copy the token** (you won't be able to see it again)

## Step 2: Set GitHub Repository Secrets

1. **Go to your GitHub repository**: https://github.com/irivers6119/c4_model
2. **Navigate to Settings** → **Secrets and variables** → **Actions**
3. **Add the following secrets**:

   - **Secret Name**: `DOCKERHUB_USERNAME`
     - **Value**: Your Docker Hub username (e.g., `irivers1982`)
   
   - **Secret Name**: `DOCKERHUB_TOKEN`
     - **Value**: The access token you created in Step 1

> **Note**: The workflow will dynamically use `${{ secrets.DOCKERHUB_USERNAME }}` to construct the repository name, making it flexible for any Docker Hub username.

## Step 3: Trigger Publishing

Once the secrets are set up, the Docker image will be automatically published when you:

1. **Push to main branch** (automatic publishing)
2. **Create a tag** (versioned publishing)
3. **Manually trigger** the workflow

### Manual Publishing Trigger

1. Go to **Actions** tab in your repository
2. Select **"Build and Publish Docker Image"** workflow
3. Click **"Run workflow"** button
4. Choose the branch (usually `main`)
5. Click **"Run workflow"**

## Step 4: Verify Publication

After the workflow completes:

1. **Check Docker Hub**: https://hub.docker.com/r/`<your-username>`/diagram-generator
2. **Verify the image is available**:
   ```bash
   docker pull <your-username>/diagram-generator:latest
   ```

> Replace `<your-username>` with your actual Docker Hub username.

## Image Tags

The following tags will be created:

- `latest` - Latest version from main branch
- `main` - Latest development build
- `v1.0.0` - Specific version tags (when you create releases)

## Using the Published Image

Once published, users can use the image:

```bash
# Basic usage
docker run --rm -v $(pwd):/workspace <your-username>/diagram-generator:latest

# With custom configuration
docker run --rm \
  -v $(pwd):/workspace \
  -e DIAGRAM_TYPES="c4,uml" \
  -e OUTPUT_FORMATS="png,svg" \
  <your-username>/diagram-generator:latest
```

> Replace `<your-username>` with the actual Docker Hub username.

## Workflow Features

The publishing workflow includes:

- ✅ **Multi-architecture builds** (AMD64, ARM64)
- ✅ **Automatic tagging** based on Git tags
- ✅ **Security scanning** with Trivy
- ✅ **Integration testing** before publishing
- ✅ **Docker Hub description sync** from README
- ✅ **Build caching** for faster builds

## Troubleshooting

### Common Issues:

1. **"push access denied, repository does not exist or may require authorization"**:
   - **Solution**: Create the Docker Hub repository first
   - Go to https://hub.docker.com/repository/create
   - Repository name: `diagram-generator`
   - Make it Public
   - Verify DOCKERHUB_USERNAME and DOCKERHUB_TOKEN secrets are set

2. **"insufficient_scope: authorization failed"**:
   - **Solution**: Check your access token permissions
   - Token must have `Read, Write, Delete` permissions
   - Recreate the token if needed

3. **"Access Denied" Error**:
   - Verify DOCKERHUB_USERNAME and DOCKERHUB_TOKEN are correctly set
   - Ensure the access token has Write permissions
   - Check that the repository name matches exactly

4. **"Repository Not Found"**:
   - Make sure the Docker Hub repository exists
   - Check the image name in the workflow matches your Docker Hub username

5. **"Build Failed"**:
   - Check the Actions logs for specific error messages
   - Verify the Dockerfile builds successfully locally

### Testing Your Setup:

Test Docker Hub authentication locally:

```bash
# Set your credentials
export DOCKERHUB_USERNAME="your-dockerhub-username"
export DOCKERHUB_TOKEN="your-access-token"

# Run the test script
./scripts/test-dockerhub-auth.sh
```

### Verification Script:

Run the setup verification in GitHub Actions:

```bash
# This runs automatically in the workflow
./scripts/verify-dockerhub-setup.sh
```

### Testing Locally:

Before publishing, you can test the image locally:

```bash
# Run the test script
./test-docker.sh

# Manual test
docker build -t test-image .
docker run --rm -v $(pwd):/workspace test-image
```

## Next Steps

1. ✅ Set up Docker Hub secrets (this step)
2. ✅ Commit and push the Docker publishing workflow
3. ✅ Monitor the first publishing run
4. ✅ Test the published image
5. ✅ Update documentation with Docker Hub links

---

**Ready to publish?** Once you've set up the secrets, push the changes to trigger the first publication!
