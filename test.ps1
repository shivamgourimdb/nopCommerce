#!/usr/bin/env pwsh

<#
.SYNOPSIS
    Karate-based test script for nopCommerce application
.DESCRIPTION
    This script runs Karate tests against a single public endpoint of a running nopCommerce application
.PARAMETER BaseUrl
    The base URL of the running nopCommerce application (e.g., http://localhost:2451)
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$BaseUrl
)

# Set error action preference
$ErrorActionPreference = "Stop"

Write-Host "=== nopCommerce Karate Test Runner ===" -ForegroundColor Green
Write-Host "Testing URL: $BaseUrl" -ForegroundColor Cyan
Write-Host "Start Time: $(Get-Date)" -ForegroundColor Cyan

# Remove trailing slash from URL
$BaseUrl = $BaseUrl.TrimEnd('/')

# Check if Karate test project exists
$karateDir = "karate-tests"
if (-not (Test-Path $karateDir)) {
    Write-Host "✗ Karate test project not found. Please run setup.ps1 first." -ForegroundColor Red
    exit 1
}

try {
    Write-Host "`nCreating Karate test feature file..." -ForegroundColor Yellow
    
    # Create the Karate feature file for homepage testing
    $featureContent = @"
Feature: nopCommerce Homepage Test

Background:
  * url '$BaseUrl'

Scenario: Test homepage endpoint
  Given url '$BaseUrl'
  When method GET
  Then status 200
  And match responseType == 'string'
  And match response contains 'html'
  And match response contains '<title>'
  And print 'Response time:', responseTime, 'ms'
  And print 'Content length:', response.length, 'bytes'

Scenario: Test homepage performance
  Given url '$BaseUrl'
  When method GET
  Then status 200
  And assert responseTime < 5000
  And print 'Performance test passed - Response time:', responseTime, 'ms (< 5000ms)'

Scenario: Test homepage content validation
  Given url '$BaseUrl'
  When method GET
  Then status 200
  And match response contains '<!DOCTYPE html'
  And match response contains '</html>'
  And print 'HTML structure validation passed'
"@
    
    $featureContent | Out-File -FilePath "$karateDir/src/test/resources/nopcommerce/homepage.feature" -Encoding UTF8
    Write-Host "✓ Karate feature file created" -ForegroundColor Green
    
    Write-Host "`nRunning Karate tests..." -ForegroundColor Yellow
    
    # Change to karate directory and run tests
    Push-Location $karateDir
    
    # Run Maven test
    $testOutput = mvn test -Dtest=NopCommerceTest 2>&1
    $exitCode = $LASTEXITCODE
    
    Write-Host "`n=== Test Output ===" -ForegroundColor Cyan
    $testOutput | ForEach-Object { Write-Host $_ }
    
    if ($exitCode -eq 0) {
        Write-Host "`n=== Test Results ===" -ForegroundColor Green
        Write-Host "✓ Karate tests PASSED" -ForegroundColor Green
        Write-Host "The nopCommerce application is responding correctly at $BaseUrl" -ForegroundColor Green
        
        # Look for test results
        if (Test-Path "target/karate-reports") {
            Write-Host "`nTest reports generated in: $karateDir/target/karate-reports" -ForegroundColor Cyan
        }
        
        exit 0
    } else {
        Write-Host "`n=== Test Results ===" -ForegroundColor Red
        Write-Host "✗ Karate tests FAILED" -ForegroundColor Red
        
        # Try to extract meaningful error information
        $errorLines = $testOutput | Where-Object { $_ -match "ERROR|FAIL|Exception" }
        if ($errorLines) {
            Write-Host "`nError details:" -ForegroundColor Red
            $errorLines | ForEach-Object { Write-Host "  $_" -ForegroundColor Red }
        }
        
        # Provide suggestions based on common issues
        if ($testOutput -match "Connection refused|ConnectException") {
            Write-Host "`nSuggestion: The application may not be running at $BaseUrl" -ForegroundColor Yellow
        } elseif ($testOutput -match "timeout|SocketTimeoutException") {
            Write-Host "`nSuggestion: The application is slow to respond or not accessible" -ForegroundColor Yellow
        } elseif ($testOutput -match "404|Not Found") {
            Write-Host "`nSuggestion: Verify the correct URL and port number" -ForegroundColor Yellow
        }
        
        exit 1
    }
}
catch {
    Write-Host "`n=== Test Results ===" -ForegroundColor Red
    Write-Host "✗ Test execution FAILED" -ForegroundColor Red
    Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
    
    # Check for common setup issues
    if ($_.Exception.Message -match "mvn|maven") {
        Write-Host "Suggestion: Maven may not be installed. Please run setup.ps1" -ForegroundColor Yellow
    } elseif ($_.Exception.Message -match "java") {
        Write-Host "Suggestion: Java may not be installed. Please run setup.ps1" -ForegroundColor Yellow
    }
    
    exit 1
}
finally {
    Pop-Location
}
