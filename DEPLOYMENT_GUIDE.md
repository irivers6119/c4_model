# End-to-End Deployment Guide

This guide will walk you through testing the GitHub Action in an external repository.

## Step 1: Create a Test Repository

1. **Create a new repository** on GitHub (or use an existing one)
   - Name: `diagram-generator-test` (or any name you prefer)
   - Initialize with a README.md
   - Make it public (for easier testing)

## Step 2: Add Test Code

Create a simple project structure in your test repository. Choose one:

### Option A: Java Spring Boot Test
```bash
mkdir -p src/main/java/com/example/demo
```

Create `src/main/java/com/example/demo/DemoApplication.java`:
```java
package com.example.demo;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@SpringBootApplication
public class DemoApplication {
    public static void main(String[] args) {
        SpringApplication.run(DemoApplication.class, args);
    }
}

@RestController
class UserController {
    
    @GetMapping("/users")
    public String getUsers() {
        return "Users endpoint";
    }
}

class User {
    private String name;
    private String email;
    
    // getters and setters
    public String getName() { return name; }
    public void setName(String name) { this.name = name; }
    public String getEmail() { return email; }
    public void setEmail(String email) { this.email = email; }
}
```

Create `pom.xml`:
```xml
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0">
    <modelVersion>4.0.0</modelVersion>
    <groupId>com.example</groupId>
    <artifactId>demo</artifactId>
    <version>0.0.1-SNAPSHOT</version>
    <packaging>jar</packaging>
    <name>demo</name>
    
    <dependencies>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-web</artifactId>
            <version>2.7.0</version>
        </dependency>
    </dependencies>
</project>
```

### Option B: Python FastAPI Test
Create `main.py`:
```python
from fastapi import FastAPI
from pydantic import BaseModel

app = FastAPI()

class User(BaseModel):
    name: str
    email: str

class UserService:
    def __init__(self):
        self.users = []
    
    def get_users(self):
        return self.users
    
    def create_user(self, user: User):
        self.users.append(user)
        return user

user_service = UserService()

@app.get("/")
async def root():
    return {"message": "Hello World"}

@app.get("/users")
async def get_users():
    return user_service.get_users()

@app.post("/users")
async def create_user(user: User):
    return user_service.create_user(user)
```

Create `requirements.txt`:
```
fastapi==0.68.0
uvicorn==0.15.0
pydantic==1.8.2
```

## Step 3: Create GitHub Actions Workflow

Create `.github/workflows/diagrams.yml`:

```yaml
name: Generate Architecture Diagrams

on:
  push:
    branches: [ main ]
  pull_request:
    branches: [ main ]
  workflow_dispatch:

jobs:
  generate-diagrams:
    runs-on: ubuntu-latest
    
    steps:
      - name: Checkout repository
        uses: actions/checkout@v4
      
      - name: Generate Architecture Diagrams
        uses: irivers6119/c4_model@main
        with:
          input-path: '.'
          diagram-types: 'c4,uml'
          output-formats: 'png,svg'
          output-path: './docs/diagrams'
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
      
      - name: Upload diagrams as artifacts
        uses: actions/upload-artifact@v4
        with:
          name: architecture-diagrams
          path: docs/diagrams/
          retention-days: 30
```

## Step 4: Test the Workflow

1. **Commit and push** your test repository:
   ```bash
   git add .
   git commit -m "Add test code and diagram generation workflow"
   git push
   ```

2. **Monitor the workflow**:
   - Go to your repository on GitHub
   - Click on the "Actions" tab
   - Watch the "Generate Architecture Diagrams" workflow run

3. **Check the results**:
   - The workflow should complete successfully
   - Artifacts should be uploaded containing the generated diagrams
   - If it's a push to main, diagrams should be committed to the `docs/diagrams/` directory

## Step 5: Test Pull Request Integration

1. **Create a new branch**:
   ```bash
   git checkout -b test-pr
   ```

2. **Make a small change** (e.g., add a comment to a class)

3. **Push and create a pull request**:
   ```bash
   git add .
   git commit -m "Test PR diagram generation"
   git push -u origin test-pr
   ```

4. **Create PR on GitHub**:
   - The workflow should run automatically
   - Check for a comment on the PR with diagram information

## Step 6: Manual Trigger Test

1. **Go to Actions tab** in your repository
2. **Find the "Generate Architecture Diagrams" workflow**
3. **Click "Run workflow"** button
4. **Watch it execute manually**

## Expected Results

After successful execution, you should see:

### Generated Files Structure:
```
docs/
  diagrams/
    analysis/
      analysis.json
      .analysis-results
    c4/
      01-context.puml
      02-container.puml
      index.md
    uml/
      class-diagram-[language].puml
      sequence-diagram-[language].puml
      overview-classes.puml
      index.md
    images/
      [generated PNG/SVG files]
    README.md
```

### GitHub Actions Logs Should Show:
```
🏗️ Unified Diagram Generator
================================
🔍 Analyzing repository...
✅ Analysis complete: application repository
📊 Generating C4 diagrams...
✅ C4 diagrams generated successfully!
📊 Generating UML diagrams...
✅ UML diagrams generated successfully!
🎨 Rendering images...
✅ Diagram generation complete!
```

### PR Comments Should Include:
- Number of diagrams generated
- Number of images rendered
- Link to generated documentation
- Summary of analysis results

## Troubleshooting

### Common Issues:

1. **"No diagrams generated"**
   - Check if your test repository has supported file types
   - Verify the input-path is correct

2. **"Permission denied"**
   - Ensure GITHUB_TOKEN has proper permissions
   - Check repository settings for Actions

3. **"Dependencies not found"**
   - The action should install all dependencies automatically
   - Check the setup step in the workflow logs

4. **"Action not found"**
   - Make sure you're using `irivers6119/c4_model@main`
   - Verify the action.yml file exists in the main repository

### Debug Mode:

Add debug environment variable:
```yaml
- name: Generate Architecture Diagrams
  uses: irivers6119/c4_model@main
  with:
    input-path: '.'
    diagram-types: 'c4,uml'
  env:
    DEBUG: 'true'
    GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
```

## Success Criteria

✅ **Workflow runs without errors**
✅ **Diagrams are generated and uploaded as artifacts**
✅ **PR comments are created automatically**
✅ **Generated diagrams are accurate and reflect the code structure**
✅ **Documentation is created with proper links**

## Next Steps

Once the end-to-end test is successful:

1. **Test with different repository types** (microservices, monorepos, etc.)
2. **Test various configuration options**
3. **Validate diagram accuracy** with complex codebases
4. **Performance testing** with larger repositories
5. **Consider publishing to GitHub Marketplace**

---

**Questions or issues?** Check the logs in the Actions tab or open an issue in the main repository.
