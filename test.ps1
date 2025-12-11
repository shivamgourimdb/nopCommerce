#!/usr/bin/env pwsh

<#
.SYNOPSIS
    Simple test script for nopCommerce application
.DESCRIPTION
    This script tests a single public endpoint of a running nopCommerce application
.PARAMETER BaseUrl
    The base URL of the running nopCommerce application (e.g., http://localhost:2451)
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$BaseUrl
)

# Set error action preference
$ErrorActionPreference = "Stop"

Write-Host "=== nopCommerce Endpoint Test ===" -ForegroundColor Green
Write-Host "Testing URL: $BaseUrl" -ForegroundColor Cyan
Write-Host "Start Time: $(Get-Date)" -ForegroundColor Cyan

# Remove trailing slash from URL
$BaseUrl = $BaseUrl.TrimEnd('/')

# Test the home page endpoint
try {
    Write-Host "`nTesting home page endpoint..." -ForegroundColor Yellow
    
    $startTime = Get-Date
    $response = Invoke-WebRequest -Uri $BaseUrl -UseBasicParsing -TimeoutSec 30
    $duration = (Get-Date) - $startTime
    
    Write-Host "✓ HTTP Request successful" -ForegroundColor Green
    Write-Host "  Status Code: $($response.StatusCode)" -ForegroundColor Gray
    Write-Host "  Response Time: $([math]::Round($duration.TotalMilliseconds))ms" -ForegroundColor Gray
    Write-Host "  Content Length: $($response.Content.Length) bytes" -ForegroundColor Gray
    
    # Basic content validation
    $content = $response.Content
    
    if ($content -match "<!DOCTYPE html|<html") {
        Write-Host "✓ Valid HTML document structure" -ForegroundColor Green
    } else {
        Write-Host "✗ Invalid HTML document structure" -ForegroundColor Red
    }
    
    if ($content -match "<title>") {
        Write-Host "✓ HTML title tag present" -ForegroundColor Green
    } else {
        Write-Host "✗ HTML title tag missing" -ForegroundColor Red
    }
    
    # Check for nopCommerce specific indicators
    if ($content -match "nopCommerce|nop-commerce" -or $response.Headers["Server"] -match "nop") {
        Write-Host "✓ nopCommerce application detected" -ForegroundColor Green
    } else {
        Write-Host "⚠ nopCommerce branding not detected (may still be valid)" -ForegroundColor Yellow
    }
    
    Write-Host "`n=== Test Results ===" -ForegroundColor Green
    Write-Host "✓ Endpoint test PASSED" -ForegroundColor Green
    Write-Host "The application is responding correctly at $BaseUrl" -ForegroundColor Green
    
    exit 0
}
catch {
    Write-Host "`n=== Test Results ===" -ForegroundColor Red
    Write-Host "✗ Endpoint test FAILED" -ForegroundColor Red
    Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
    
    if ($_.Exception.Message -match "timeout|timed out") {
        Write-Host "Suggestion: The application may be slow to respond or not running" -ForegroundColor Yellow
    } elseif ($_.Exception.Message -match "connection|network") {
        Write-Host "Suggestion: Check if the application is running at $BaseUrl" -ForegroundColor Yellow
    } elseif ($_.Exception.Message -match "404|not found") {
        Write-Host "Suggestion: Verify the correct URL and port number" -ForegroundColor Yellow
    }
    
    exit 1
}
