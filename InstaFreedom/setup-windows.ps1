<# 
.SYNOPSIS
    InstaFreedom Windows Setup Script
.DESCRIPTION
    Helps set up the InstaFreedom project on Windows with VS Code and Git
#>

param(
    [string]$GitHubUsername = ""
)

Write-Host "===========================================" -ForegroundColor Cyan
Write-Host "   InstaFreedom Windows Setup Helper" -ForegroundColor Cyan
Write-Host "===========================================" -ForegroundColor Cyan
Write-Host ""

# Check prerequisites
Write-Host "Checking prerequisites..." -ForegroundColor Yellow

$errors = @()

# Check Git
if (!(Get-Command git -ErrorAction SilentlyContinue)) {
    $errors += "Git not found. Install from https://git-scm.com/download/win"
} else {
    Write-Host "✓ Git found: $(git --version)" -ForegroundColor Green
}

# Check VS Code
if (!(Get-Command code -ErrorAction SilentlyContinue)) {
    $errors += "VS Code not found. Install from https://code.visualstudio.com/"
} else {
    Write-Host "✓ VS Code found" -ForegroundColor Green
}

# Check GitHub CLI (optional)
if (Get-Command gh -ErrorAction SilentlyContinue) {
    Write-Host "✓ GitHub CLI found: $(gh --version | Select-Object -First 1)" -ForegroundColor Green
} else {
    Write-Host "⚠ GitHub CLI not found (optional). Install from https://cli.github.com/" -ForegroundColor Yellow
}

if ($errors.Count -gt 0) {
    Write-Host "`nErrors found:" -ForegroundColor Red
    $errors | ForEach-Object { Write-Host "  ✗ $_" -ForegroundColor Red }
    Write-Host "`nPlease install missing prerequisites and re-run." -ForegroundColor Red
    exit 1
}

Write-Host "`nPrerequisites OK!" -ForegroundColor Green

# Get GitHub username if not provided
if (-not $GitHubUsername) {
    $GitHubUsername = Read-Host "Enter your GitHub username"
}

if (-not $GitHubUsername) {
    Write-Host "GitHub username required!" -ForegroundColor Red
    exit 1
}

# Repository URL
$repoUrl = "https://github.com/$GitHubUsername/InstaFreedom.git"
Write-Host "`nRepository: $repoUrl" -ForegroundColor Cyan

# Check if repo exists on GitHub
if (Get-Command gh -ErrorAction SilentlyContinue) {
    Write-Host "Checking GitHub repository..." -ForegroundColor Yellow
    $repoExists = gh repo view "$GitHubUsername/InstaFreedom" 2>$null
    if (-not $repoExists) {
        Write-Host "Repository doesn't exist. Create it at https://github.com/new" -ForegroundColor Yellow
        Write-Host "  Name: InstaFreedom" -ForegroundColor Yellow
        Write-Host "  Visibility: Private" -ForegroundColor Yellow
        Write-Host "  Don't initialize with README, .gitignore, or license" -ForegroundColor Yellow
        Read-Host "Press Enter after creating the repository..."
    } else {
        Write-Host "✓ Repository exists on GitHub" -ForegroundColor Green
    }
}

# Initialize git and push
Write-Host "`nInitializing local repository..." -ForegroundColor Yellow

if (-not (Test-Path ".git")) {
    git init
    Write-Host "✓ Git initialized" -ForegroundColor Green
} else {
    Write-Host "✓ Already a git repository" -ForegroundColor Green
}

git add .
git commit -m "Initial commit: InstaFreedom starter project" 2>$null
if ($LASTEXITCODE -ne 0) {
    Write-Host "⚠ Nothing to commit (already committed?)" -ForegroundColor Yellow
}

git branch -M main
git remote remove origin 2>$null
git remote add origin $repoUrl

Write-Host "Pushing to GitHub..." -ForegroundColor Yellow
git push -u origin main

if ($LASTEXITCODE -eq 0) {
    Write-Host "`n✅ Successfully pushed to GitHub!" -ForegroundColor Green
    Write-Host "Repository: https://github.com/$GitHubUsername/InstaFreedom" -ForegroundColor Cyan
    
    # Open in VS Code
    Write-Host "`nOpening in VS Code..." -ForegroundColor Yellow
    code .
    
    Write-Host "`n===========================================" -ForegroundColor Cyan
    Write-Host "   Next Steps:" -ForegroundColor Cyan
    Write-Host "===========================================" -ForegroundColor Cyan
    Write-Host "1. Go to GitHub repo → Settings → Secrets and variables → Actions"
    Write-Host "2. Add these secrets:"
    Write-Host "   - APPLE_ID: your Apple ID email"
    Write-Host "   - APPLE_PASSWORD: App-specific password (from appleid.apple.com)"
    Write-Host "   - APPLE_TEAM_ID: Your Team ID (from developer.apple.com)"
    Write-Host "3. Go to Actions tab → Run 'iOS Build' workflow"
    Write-Host "4. Download .ipa from artifacts when build completes"
    Write-Host "5. Install via AltStore on Windows"
    Write-Host ""
    Write-Host "See README.md for detailed instructions." -ForegroundColor Cyan
} else {
    Write-Host "`n❌ Push failed. Check your credentials and repository settings." -ForegroundColor Red
    exit 1
}