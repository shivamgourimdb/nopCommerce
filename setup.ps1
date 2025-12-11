#!/usr/bin/env pwsh

<#
.SYNOPSIS
    Setup script for nopCommerce testing prerequisites
.DESCRIPTION
    This script installs all the prerequisites needed to run tests against nopCommerce application
.PARAMETER Force
    Force reinstallation of components
#>

param(
    [switch]$Force
)

# Set error action preference
$ErrorActionPreference = "Stop"

Write-Host "=== nopCommerce Test Setup Script ===" -ForegroundColor Green
Write-Host "Installing prerequisites for testing nopCommerce application..." -ForegroundColor Yellow

# Function to check if a command exists
function Test-CommandExists {
    param($Command)
    $null = Get-Command $Command -ErrorAction SilentlyContinue
    return $?
}

# Function to get .NET version
function Get-DotNetVersion {
    try {
        $version = dotnet --version 2>$null
        return $version
    }
    catch {
        return $null
    }
}

# Function to install Chocolatey (Windows package manager)
function Install-Chocolatey {
    if (-not (Test-CommandExists "choco")) {
        Write-Host "Installing Chocolatey..." -ForegroundColor Yellow
        Set-ExecutionPolicy Bypass -Scope Process -Force
        [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
        Invoke-Expression ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))
        refreshenv
    } else {
        Write-Host "✓ Chocolatey already installed" -ForegroundColor Green
    }
}

# Check operating system
$IsWindows = $PSVersionTable.PSVersion.Major -ge 6 ? $IsWindows : $true
$IsMacOS = $PSVersionTable.PSVersion.Major -ge 6 ? $IsMacOS : $false
$IsLinux = $PSVersionTable.PSVersion.Major -ge 6 ? $IsLinux : $false

Write-Host "Detected OS: Windows=$IsWindows, macOS=$IsMacOS, Linux=$IsLinux" -ForegroundColor Cyan

# 1. Install .NET 9.0 SDK
Write-Host "`n1. Checking .NET SDK..." -ForegroundColor Cyan
$dotnetVersion = Get-DotNetVersion

if ($dotnetVersion -and $dotnetVersion.StartsWith("9.") -and -not $Force) {
    Write-Host "✓ .NET SDK $dotnetVersion already installed" -ForegroundColor Green
} else {
    Write-Host "Installing .NET 9.0 SDK..." -ForegroundColor Yellow
    
    if ($IsWindows) {
        Install-Chocolatey
        choco install dotnet-9.0-sdk -y
    } elseif ($IsMacOS) {
        if (Test-CommandExists "brew") {
            brew install --cask dotnet-sdk
        } else {
            Write-Host "Please install Homebrew first: /bin/bash -c `"`$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)`"" -ForegroundColor Red
            exit 1
        }
    } elseif ($IsLinux) {
        # Ubuntu/Debian
        if (Test-CommandExists "apt-get") {
            sudo apt-get update
            sudo apt-get install -y dotnet-sdk-9.0
        }
        # CentOS/RHEL/Fedora
        elseif (Test-CommandExists "dnf") {
            sudo dnf install -y dotnet-sdk-9.0
        }
        # Arch Linux
        elseif (Test-CommandExists "pacman") {
            sudo pacman -S dotnet-sdk
        }
        else {
            Write-Host "Please install .NET 9.0 SDK manually from: https://dotnet.microsoft.com/download" -ForegroundColor Red
            exit 1
        }
    }
}

# Verify .NET installation
$dotnetVersion = Get-DotNetVersion
if (-not $dotnetVersion) {
    Write-Host "✗ Failed to install .NET SDK" -ForegroundColor Red
    exit 1
} else {
    Write-Host "✓ .NET SDK $dotnetVersion installed successfully" -ForegroundColor Green
}

# 2. Install Java (required for Karate)
Write-Host "`n2. Installing Java..." -ForegroundColor Cyan

if ($IsWindows) {
    if (-not (Test-CommandExists "java")) {
        Write-Host "Installing Java..." -ForegroundColor Yellow
        Install-Chocolatey
        choco install openjdk11 -y
        refreshenv
    } else {
        Write-Host "✓ Java already installed" -ForegroundColor Green
    }
} elseif ($IsMacOS) {
    if (Test-CommandExists "brew") {
        if (-not (Test-CommandExists "java")) {
            brew install openjdk@11
        } else {
            Write-Host "✓ Java already available" -ForegroundColor Green
        }
    }
} elseif ($IsLinux) {
    if (Test-CommandExists "apt-get") {
        sudo apt-get install -y openjdk-11-jdk
    } elseif (Test-CommandExists "dnf") {
        sudo dnf install -y java-11-openjdk-devel
    } elseif (Test-CommandExists "pacman") {
        sudo pacman -S jdk11-openjdk
    }
}

# Verify Java installation
try {
    $javaVersion = java -version 2>&1 | Select-String "version" | Select-Object -First 1
    Write-Host "✓ Java installed: $javaVersion" -ForegroundColor Green
} catch {
    Write-Host "✗ Java installation verification failed" -ForegroundColor Red
}

# 3. Install Maven (required for Karate)
Write-Host "`n3. Installing Maven..." -ForegroundColor Cyan

if ($IsWindows) {
    if (-not (Test-CommandExists "mvn")) {
        Write-Host "Installing Maven..." -ForegroundColor Yellow
        choco install maven -y
        refreshenv
    } else {
        Write-Host "✓ Maven already installed" -ForegroundColor Green
    }
} elseif ($IsMacOS) {
    if (Test-CommandExists "brew") {
        if (-not (Test-CommandExists "mvn")) {
            brew install maven
        } else {
            Write-Host "✓ Maven already available" -ForegroundColor Green
        }
    }
} elseif ($IsLinux) {
    if (Test-CommandExists "apt-get") {
        sudo apt-get install -y maven
    } elseif (Test-CommandExists "dnf") {
        sudo dnf install -y maven
    } elseif (Test-CommandExists "pacman") {
        sudo pacman -S maven
    }
}

# Verify Maven installation
try {
    $mavenVersion = mvn -version 2>&1 | Select-String "Apache Maven" | Select-Object -First 1
    Write-Host "✓ Maven installed: $mavenVersion" -ForegroundColor Green
} catch {
    Write-Host "✗ Maven installation verification failed" -ForegroundColor Red
}

# 4. Create Karate test project
Write-Host "`n4. Creating Karate test project..." -ForegroundColor Cyan

$karateDir = "karate-tests"
if (-not (Test-Path $karateDir)) {
    Write-Host "Creating Karate test project..." -ForegroundColor Yellow
    
    # Create directory structure
    New-Item -ItemType Directory -Path "$karateDir/src/test/java/nopcommerce" -Force | Out-Null
    New-Item -ItemType Directory -Path "$karateDir/src/test/resources/nopcommerce" -Force | Out-Null
    
    # Create pom.xml for Maven
    $pomContent = @"
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0"
         xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:schemaLocation="http://maven.apache.org/POM/4.0.0 
         http://maven.apache.org/xsd/maven-4.0.0.xsd">
    <modelVersion>4.0.0</modelVersion>
    
    <groupId>com.nopcommerce</groupId>
    <artifactId>karate-tests</artifactId>
    <version>1.0.0</version>
    <packaging>jar</packaging>
    
    <properties>
        <maven.compiler.source>11</maven.compiler.source>
        <maven.compiler.target>11</maven.compiler.target>
        <karate.version>1.4.1</karate.version>
        <junit.version>5.10.1</junit.version>
    </properties>
    
    <dependencies>
        <dependency>
            <groupId>com.intuit.karate</groupId>
            <artifactId>karate-junit5</artifactId>
            <version>`${karate.version}</version>
            <scope>test</scope>
        </dependency>
        <dependency>
            <groupId>org.junit.jupiter</groupId>
            <artifactId>junit-jupiter</artifactId>
            <version>`${junit.version}</version>
            <scope>test</scope>
        </dependency>
    </dependencies>
    
    <build>
        <testResources>
            <testResource>
                <directory>src/test/resources</directory>
            </testResource>
        </testResources>
        <plugins>
            <plugin>
                <groupId>org.apache.maven.plugins</groupId>
                <artifactId>maven-surefire-plugin</artifactId>
                <version>3.2.2</version>
                <configuration>
                    <includes>
                        <include>**/*Test.java</include>
                    </includes>
                </configuration>
            </plugin>
        </plugins>
    </build>
</project>
"@
    
    $pomContent | Out-File -FilePath "$karateDir/pom.xml" -Encoding UTF8
    
    # Create Karate test runner
    $testRunnerContent = @"
package nopcommerce;

import com.intuit.karate.junit5.Karate;

class NopCommerceTest {
    
    @Karate.Test
    Karate testHomePage() {
        return Karate.run("homepage").relativeTo(getClass());
    }
}
"@
    
    $testRunnerContent | Out-File -FilePath "$karateDir/src/test/java/nopcommerce/NopCommerceTest.java" -Encoding UTF8
    
    Write-Host "✓ Karate test project created" -ForegroundColor Green
} else {
    Write-Host "✓ Karate test project already exists" -ForegroundColor Green
}

# 5. Install additional testing tools
Write-Host "`n5. Installing additional testing tools..." -ForegroundColor Cyan

if ($IsWindows) {
    # Install curl for API testing (if not available)
    if (-not (Test-CommandExists "curl")) {
        Write-Host "Installing curl..." -ForegroundColor Yellow
        choco install curl -y
    } else {
        Write-Host "✓ curl already available" -ForegroundColor Green
    }
    
    # Install jq for JSON processing
    if (-not (Test-CommandExists "jq")) {
        Write-Host "Installing jq..." -ForegroundColor Yellow
        choco install jq -y
    } else {
        Write-Host "✓ jq already available" -ForegroundColor Green
    }
} elseif ($IsMacOS) {
    if (Test-CommandExists "brew") {
        if (-not (Test-CommandExists "jq")) {
            brew install jq
        } else {
            Write-Host "✓ jq already available" -ForegroundColor Green
        }
    }
} elseif ($IsLinux) {
    if (Test-CommandExists "apt-get") {
        sudo apt-get install -y curl jq
    } elseif (Test-CommandExists "dnf") {
        sudo dnf install -y curl jq
    } elseif (Test-CommandExists "pacman") {
        sudo pacman -S curl jq
    }
}

# 6. Verify nopCommerce project structure
Write-Host "`n6. Verifying nopCommerce project structure..." -ForegroundColor Cyan

$requiredFiles = @(
    "src/NopCommerce.sln",
    "src/Presentation/Nop.Web/Nop.Web.csproj",
    "src/Tests/Nop.Tests/Nop.Tests.csproj",
    "global.json"
)

$missingFiles = @()
foreach ($file in $requiredFiles) {
    if (-not (Test-Path $file)) {
        $missingFiles += $file
    }
}

if ($missingFiles.Count -gt 0) {
    Write-Host "✗ Missing required files:" -ForegroundColor Red
    $missingFiles | ForEach-Object { Write-Host "  - $_" -ForegroundColor Red }
    Write-Host "Please ensure you're running this script from the nopCommerce root directory." -ForegroundColor Red
    exit 1
} else {
    Write-Host "✓ All required project files found" -ForegroundColor Green
}

# 7. Restore NuGet packages
Write-Host "`n7. Restoring NuGet packages..." -ForegroundColor Cyan
try {
    Push-Location "src"
    dotnet restore
    Write-Host "✓ NuGet packages restored successfully" -ForegroundColor Green
} catch {
    Write-Host "✗ Failed to restore NuGet packages: $_" -ForegroundColor Red
    exit 1
} finally {
    Pop-Location
}

# 8. Build the test project
Write-Host "`n8. Building test project..." -ForegroundColor Cyan
try {
    Push-Location "src"
    dotnet build Tests/Nop.Tests/Nop.Tests.csproj --configuration Release --no-restore
    Write-Host "✓ Test project built successfully" -ForegroundColor Green
} catch {
    Write-Host "✗ Failed to build test project: $_" -ForegroundColor Red
    exit 1
} finally {
    Pop-Location
}

# 9. Create test results directory
Write-Host "`n9. Creating test results directory..." -ForegroundColor Cyan
$testResultsDir = "TestResults"
if (-not (Test-Path $testResultsDir)) {
    New-Item -ItemType Directory -Path $testResultsDir | Out-Null
}
Write-Host "✓ Test results directory ready: $testResultsDir" -ForegroundColor Green

Write-Host "`n=== Setup Complete ===" -ForegroundColor Green
Write-Host "All prerequisites have been installed successfully!" -ForegroundColor Green
Write-Host "You can now run tests using: .\test.ps1 <base_url>" -ForegroundColor Yellow
Write-Host "Example: .\test.ps1 http://localhost:2451" -ForegroundColor Yellow
