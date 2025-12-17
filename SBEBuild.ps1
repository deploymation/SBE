 <#############################################################
 #                                                            #
 # Copyright (C) Microsoft Corporation. All rights reserved.  #
 #                                                            #
 #############################################################>

#requires -Version 5

<#
.SYNOPSIS
    Builds and/or validates Solution Builder Extension packages for Azure Stack HCI.

.DESCRIPTION
    Builds and/or validates Solution Builder Extension packages for Azure Stack HCI.

.PARAMETER Path
    Specifies the path to the existing package to be validated.

.PARAMETER ParentPath
    Specifies the path to an existing validated and signed package that was used as the parent for the pacakge
    to be validated.  This option allows for fast pathing a package with only disk and/or license file changes.

.PARAMETER SourcePath
    Specifies the path containing all OEM files.

    This path must include mandatory folders:
    - Configuration
        - CodeIntegrity
        - Disks
        - SolutionExtension

    The path may also include include optional folders:
    - CAUPlugins
    - DriveFirmware
    - DriversFE
    - Software

    All others content in the path will be ignored.

.PARAMETER OutputPath
    Specifies the path to create the package.  Defaults to the same path as SourcePath.

.PARAMETER Publisher
    Specifies the Publisher name to be included in metadata.  Must be 1 to 20 characters and not only contain whitespace.

.PARAMETER LicenseUri
    Supported with SBE version 4.1 and newer only - Highly available URI to include as part of your EULA (End User License Agreement) for your SBE package and its contents.

    Will be displayed by Azure portal (AUM) pages, Get-SolutionUpdate, and Start-SolutionUpdate as part of standardized SBE
    licensing notification to make the user aware of the licensing terms prior to each upgrade (similar to WAC extension 
    licensing notification)

.PARAMETER Copyright
    Supported with SBE version 4.1 and newer only - Copyright notice text for your SBE package.

    Will be displayed by Azure portal (AUM) pages, Get-SolutionUpdate, and Start-SolutionUpdate as part of standardized SBE
    copyright notification to make the user aware of the copyright prior to each upgrade (similar to WAC extension 
    copyright notification)

    Example : -Copyright "Copyright (C) Contoso Corp 2024.  All rights reserved."

.PARAMETER PartnerProperties
    Supported with SBE version 4.1 and newer only - a json-schema style property definition
    of fixed-value and customer-modifiable PartnerProperties.

    Should be http://json-schema.org/draft-07/schema based definition of array of objects that
    align to the propertySchema.json schema provided in the same directory of SBEBuild.ps1.

    TIP: If reading JSON for PartnerProperties as string from a file make sure to use 'Get-Content -Raw'

    Example : Shows syntax defining 1 fixed-value property and 3 customer-modifiable properties

    {
      "DownloadEndpoint": {
        "title": "SBE Download Endpoint Address",
        "description": "Use this property to set Description when Get-SBEProperty is called",
        "$comment": "Example of a fixed-value property. You could use this field for your own comment.",
        "const": "https://contoso.com/SBE/download",
        "type": "string"
      },
      "EnableBMCIpV6": {
        "title": "Enable IPv6 for BMC",
        "description": "Use this property to set Description when Get-SBEProperty is called",
        "$comment": "Example of a boolean customer-modifiable property. You could use this field for your own comment.",
        "default": false,
        "type": "boolean"
      },
      "PhoneHomePort": {
        "title": "Contoso Phone Home Support TCP Port",
        "description": "Use this property to set Description when Get-SBEProperty is called",
        "$comment": "Example of a string customer-modifiable property with regexp validation. You could use this field for your own comment.",
        "default": "1653",
        "type": "string",
        "minLength": 1,
        "maxLength": 8,
        "pattern": "^\\d+$"
      },
      "BMCSecurityState": {
        "title": "Contoso BMC SecurityState",
        "description": "Use this property to set Description when Get-SBEProperty is called",
        "$comment": "Example of a string customer-modifiable property with an enum list. You could use this field for your own comment.",
        "default": "HighSecurity",
        "type": "string",
        "enum": [
          "Normal",
          "HighSecurity",
          "FIPS140-3",
          "CNSA",
          "LockedDown-NoAccess"
        ]
      }
    }

.PARAMETER CredentialListSchema
    Supported with SBE version 4.1 and newer only - a schema list for secrets the SBE wants provided
    by users and provided back to SBE interfaces as CredentialList.

    TIP: If reading JSON for CredentialList as string from a file make sure to use 'Get-Content -Raw'

    Example : Shows syntax defining 2 credentials that you want users to provide

    !!! PREVIEW - json schema and implementation of CredentialList are in evaluation and subject to change - PREVIEW !!!
    [
      {
        "secretName": "BMCAdminUserCred",
        "title": "BMC Service User",
        "description": "BMC Service User account for performing firmware updates and health monitoring",
        "usernameRules": {
          "minLength": 6,
          "maxLength": 16
        },
        "passwordRules": {
          "minLength": 8,
          "maxLength": 20
        }
      },
      {
        "secretName": "DownloadConnectorCred",
        "title": "SBE Update Download User",
        "description": "Account for downloading SBE updates from contoso.com",
        "usernameRules": {
          "minLength": 6,
          "maxLength": 12
        },
        "passwordRules": {
          "minLength": 6,
          "maxLength": 22
        }
      }
    ]
    !!! PREVIEW - json schema and implementation of CredentialList are in evaluation and subject to change - PREVIEW !!!

.PARAMETER Family
    Specifies the family name to be included in metadata.  Must be 1 to 20 characters and not only contain whitespace.

.PARAMETER SupportedModels
    Specifies the models supported by this package as an array of strings. This parmeter is mutually exclusive with SupportedModelsXml.

.PARAMETER SupportedModelsXml
    XML formatted string representing the models supported by this package. This parameter is mutually exclusive with SupportedModels.

    TIP: Use this parameter if you need to specify SupportedSKUs or NotSupportedSKUs attributes for one or more models.

    Example : SBE supports the following a model that is particular to 3 SKUs and another model that is not supported on 2 SKUs:

    <SupportedModels>
      <SupportedModel SupportedSKUs="P65984;SKU2;SKU3">ContosoModel1</SupportedModel>
      <SupportedModel NotSupportedSKUs="P65984C21;SKU4">ContosoModel2</SupportedModel>
    </SupportedModels>

.PARAMETER ReleaseType
    Specifies the Release Type for the SBE (Defaults to Draft):
    - Draft = Creates a single-entry manifest with wildcarded <ValidatedConfiguration> element that will install on any solution and can be test-signed.
    - FirstRelease = Creates the first ready-to-release SBE manifest for a publisher. This will only have 1x <ApplicableUpdate> entry.
    - Release = Creates a full manifest with entries for all <ApplicableUpdates> to date (all SBE releases from publisher to date) with the new version being the newest.

    Note: Both "FirstRelease" and "Release" packages must have officially signed SolutionExtension module and provide -SupportedScenariosXML

.PARAMETER PriorReleaseManifest
    Specifies the path to the SBE_discovery*.xml file from the most recent official release for the publisher. Required for ReleaseType="Release" builds.

.PARAMETER SupportedScenariosXML
    XML formatted string representing the configurations that new "Release" type SBE is expected to support.

    Example 1 : SBE can be installed along with the 10.2303.*.* series of solution updates:

    <ValidatedConfigurations>
      <RequiredPackages>
        <Package Type="Solution" Version="10.2303.*.*" Inject="true" />
      </RequiredPackages>
    </ValidatedConfigurations>

    Example 2 : SBE can be installed along with the 10.2303.*.* or 10.2306.*.* series of solution updates:

    <ValidatedConfigurations>
      <RequiredPackages>
        <Package Type="Solution" Version="10.2303.*.*" Inject="true" />
        <!-- additional Packages elements of the same "Type" count as an "or" clause -->
        <Package Type="Solution" Version="10.2306.*.*" Inject="true" />
      </RequiredPackages>
    </ValidatedConfigurations>

    Example 3 : SBE can be installed along with the 10.2303.*.* series of solution updates or 
                on it's own (outside of a solution update) as long as the SBE version installed is 4.0.2301.* or 4.0.2302.*

    <ValidatedConfigurations>
      <RequiredPackages>
        <Package Type="Solution" Version="10.2303.*.*" Inject="true" />
      </RequiredPackages>
      <!-- additional RequiredPackages elements count as an "or" clause -->
      <RequiredPackages>
        <Package Type="SBE" Version="4.0.2301.*" />
        <Package Type="SBE" Version="4.0.2302.*" />
      </RequiredPackages>
    </ValidatedConfigurations>

    Example 4 : SBE can be installed along with the 10.2303.*.* series of solution updates or 
                on it's own (outside of a solution update) in all cases (regardless of everything else)

    <ValidatedConfigurations>
      <RequiredPackages>
        <Package Type="Solution" Version="10.2303.*.*" Inject="true" />
      </RequiredPackages>
      <!-- additional RequiredPackages elements count as an "or" clause -->
      <RequiredPackages>
        <Package Type="SBE" Version="2.1.*.*" Family="*" />
        <Package Type="SBE" Version="4.*.*.*" Family="*" />
      </RequiredPackages>
    </ValidatedConfigurations>

    Example 5 : SBE can be installed along with 2311 series of solution updates where the solution update version >= 10.2311.2.5.

    <ValidatedConfigurations>
      <RequiredPackages>
        <Package Type="Solution" Version="10.2311.*.*" Inject="true" MinVersionRequired="10.2311.2.5" />
      </RequiredPackages>
    </ValidatedConfigurations>

.PARAMETER Version
    Specifies the SBE package version to be included in metadata.

.PARAMETER PolicyVersion
    Specifies the WDAC Policy version to use (Version will be used as WDAC policy version by default).

.PARAMETER UpdateName
    Specifies the update name to be included in metadata.  Defaults to "Publisher-Version".

.PARAMETER Description
    Specifies the description to be included in metadata.  Defaults to "Publisher-Version".

.PARAMETER KBLink
    Specifies the Release Notes or information URI that will be used to direct customers to obtain the SBE.

    Recommended to be URI that can be defined in advance of final release validation (so the XML can be final before Microsoft signs it).

.PARAMETER NotifyMsg
    Specifies the NotifyMsg for a version 3.x package.

.PARAMETER ZipUri
    If specified, connected stamps will support downloading the SBE_publisher_family_version.zip file (won't require side-load).

    Should be a publicly available HTTPS endpoint that can be used by URP to download the SBE *.zip file. Should not require authentication.

    Recommended to be URI that can be defined in advance of final release validation (so the XML can be final before Microsoft signs it).

.PARAMETER MetadataUri
    If specified, connected stamps will support downloading the SBE_publisher_family_version.xml "metadata" file (won't require side-load).
    
    Should be a publicly available HTTPS endpoint that can be used by URP to download the metadata file. Should not require authentication.

    Recommended to be URI that can be defined in advance of final release validation (so the XML can be final before Microsoft signs it).

.PARAMETER Hotfix
    Specifies that the build is a hotfix so skips metadata version format test.

.PARAMETER SkipSignatureVerify
    Specifies the PowerShell Module signature test (only recommended if tracking a bug to get a signing cert from a trusted issuer)

.PARAMETER SkipWDACVerify
    Specifies the WDAC policy generation and verification test (only recommended to save time for unit test scenarios that don't require WDAC verification).

.PARAMETER AllowDrainAfterInstall
    Allow a SBE to be built that doesn't use the ForcePauseAndDrain CAU parameter. We assume most partners should prefer ForcePausAndDrain to assure
    no workload is running on the node during the install of SBE updates.

    Only use if your plugins do not actively install updates during the install phase of your SBE (e.g. they only stage things with the updates to install on next reboot).
    This is not recommended for most partners.

.PARAMETER TestSigning
    Specifies the a test signed package be created.

.PARAMETER TestPath
    Specifies a path to a folder to be included when generating test signing policy.

.PARAMETER ReturnResults
    Return results as variables instead of only writing messages to terminal via Write-Host. Recommended for non-interactive use (e.g. calling in build pipeline).
    The order of objects returned are as follows:
    - Validate
    - Disks
    - Drivers
    - Software
    - ResultsFile

.NOTES
    Version : 10.2510.1001.2017
#>

[CmdletBinding(DefaultParameterSetName = 'Build')]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSAvoidUsingPlainTextForPassword", "")]
Param (
    [Parameter(ParameterSetName = 'Validate', Mandatory = $true)]
    [System.String]
    $Path,

    [Parameter(ParameterSetName = 'Validate')]
    [System.String]
    $ParentPath,

    [Parameter(ParameterSetName = 'Build', Mandatory = $true)]
    [System.String]
    $SourcePath,

    [Parameter(ParameterSetName = 'Build')]
    [System.String]
    $OutputPath = $PSScriptRoot,

    [Parameter(ParameterSetName = 'Build', Mandatory = $true)]
    [System.String]
    $Publisher,

    [Parameter(ParameterSetName = 'Build', Mandatory = $false)]
    [System.Uri]
    $LicenseUri,

    [Parameter(ParameterSetName = 'Build', Mandatory = $false)]
    [System.String]
    $Copyright,

    [Parameter(ParameterSetName = 'Build', Mandatory = $false)]
    [System.String]
    $PartnerProperties = "{}",

    [Parameter(ParameterSetName = 'Build', Mandatory = $false)]
    [System.String]
    $CredentialListSchema = "[]",

    [Parameter(ParameterSetName = 'Build', Mandatory = $true)]
    [System.String]
    $Family,

    [Parameter(ParameterSetName = 'Build', Mandatory = $false)]
    [System.String[]]
    $SupportedModels,

    [Parameter(ParameterSetName = 'Build', Mandatory = $false)]
    [System.Xml.XmlDocument]
    $SupportedModelsXML = "",

    [Parameter(ParameterSetName = 'Build', Mandatory = $false)]
    [ValidateSet('Draft','FirstRelease','Release')]
    [System.String]
    $ReleaseType = "Draft",

    [Parameter(ParameterSetName = 'Build')]
    [System.String]
    $PriorReleaseManifest,

    [Parameter(ParameterSetName = 'Build', Mandatory = $false)]
    [System.Xml.XmlDocument]
    $SupportedScenariosXML = "<ValidatedConfigurations><RequiredPackages /></ValidatedConfigurations>",

    [Parameter(ParameterSetName = 'Build', Mandatory = $true)]
    [System.Version]
    $Version,

    [Parameter(ParameterSetName = 'Build', Mandatory = $false)]
    [System.Version]
    $PolicyVersion,

    [Parameter(ParameterSetName = 'Build')]
    [System.String]
    $UpdateName = "SBE_${Publisher}_${Family}_${Version}",

    [Parameter(ParameterSetName = 'Build')]
    [System.String]
    $Description = "$Publisher $Family Solution Builder Extension",

    [Parameter(ParameterSetName = 'Build')]
    [System.Uri]
    $KBLink,

    [Parameter(ParameterSetName = 'Build')]
    [System.String]
    $NotifyMsg,

    [Parameter(ParameterSetName = 'Build')]
    [System.Uri]
    $ZipUri = "",

    [Parameter(ParameterSetName = 'Build')]
    [System.Uri]
    $MetadataUri = "",

    [Switch]
    $Hotfix,

    [Switch]
    $SkipSignatureVerify,

    [Switch]
    $SkipWDACVerify,

    [Switch]
    $AllowDrainAfterInstall,

    [Parameter(ParameterSetName = 'Build')]
    [Switch]
    $TestSigning,

    [Parameter(ParameterSetName = 'Build')]
    [System.String]
    $TestPath,

    [Alias('OEMBuild')]
    [Switch]
    $ReturnResults
)

$scriptInfo = (Get-Help $PSCommandPath -Full).PSExtended.AlertSet.Alert.Text
if ($null -ne $scriptInfo) {
    [string]$scriptVersion = ($scriptInfo | Select-String "Version").ToString().Split(':')[1].Trim()
}
Write-Host "SBEBuildVersion : $scriptVersion" -ForegroundColor Cyan

#region Functions

function Test-Elevated {
    [CmdletBinding()]
    Param ()

    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal $identity
    return $principal.IsInRole([Security.Principal.WindowsBuiltinRole]::Administrator)
}

function Test-SBEPackageFiles {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [Switch]
        $MicrosoftSigned,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [System.String[]]
        $SkipTests
    )

    $result = $true
    Write-Host "Validating SBE package files in '$($Path)'..." -ForegroundColor White
    # Test folder exists
    $result = Test-Exists -Path $Path -ResultsFile $ResultsFile -SkipTests $SkipTests
    # Test exactly one SBE_Discovery*.xml file exists
    if ($result) {
        $testName = "SingleDiscoveryXML"
        $testDescription = "Testing only one SBE_Discovery*.xml file exists in $Path"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        if ($xmlFile = Get-ChildItem -Path $Path -Filter 'SBE_Discovery*.xml' -File) {
            if ($xmlFile.Count -eq 1) {
                Write-Pass -NoNewLine
                Write-Host ", $($xmlFile.Name)" -ForegroundColor White
            } else {
                Write-Fail -NoNewLine
                Write-Host ", multiple SBE_Discovery*.xml files exist" -ForegroundColor White
                $result = $false
            }
        } else {
            Write-Fail -NoNewLine
            Write-Host ", no SBE_Discovery*.xml files exist" -ForegroundColor White
            $result = $false
        }
        # NOTE: This test intentionally not skippable
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result -Data $xmlFile.FullName
    }
    # Test SBE_Discovery manifest exists and is valid
    $sbeManifest = $null
    if ($result) {
        $sbeManifestName = $xmlFile.Name
        $testName = "ImportableSBEManifest"
        $testDescription = "Testing SBE Manifest is importable"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        $result = Test-XML -Path $Path -Filename $sbeManifestName -FullPath -ResultsFile $ResultsFile -SkipTests $SkipTests
        if ($result) {
            # Get metadata, adding values to results file
            $testedSEManifestPath = Join-Path -Path $Path -ChildPath $sbeManifestName
            if (-not ($sbeManifest = Import-Xml -Path $testedSEManifestPath)) {
                $result = $false
            }
            
        }
    }
    # Test SBE_Discovery manifest has non-overlapping solution versions for injection
    if ($result) {
        $testName = "NonOverlappingSolutionVersionsInSBEManifest"
        $testDescription = "Testing SBE Manifest has non-overlapping solution versions for injection"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        $result = Test-OverlappingVersions -SbeManifest $sbeManifest -ResultsFile $ResultsFile
    }

    if ($result) {
        Write-Pass
    }
    else {
        Write-Fail
    }
    Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result -Data $xmlFile.FullName

    $zipFromManifest = $null
    $metadataFromManifest = $null
    if ($result) {
        $applicableFileList = [array]$sbeManifest.SelectNodes("//ApplicableUpdate/File")

        $testName = "ApplicableFilePresent"
        $testDescription = "Testing zip file matches an ApplicableUpdate File element"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        if ($applicableFileList) {
            foreach ($file in $applicableFileList) {
                $potentialZipPath = Join-Path -Path $Path -ChildPath $file.Name
                if (Test-Path -Path $potentialZipPath -PathType Leaf) {
                    $zipFromManifest = $potentialZipPath
                    Write-Pass -NoNewLine
                    Write-Host ", $($file.Name)" -ForegroundColor White
                }
            }
            if ($null -eq $zipFromManifest) {
                Write-Fail
                $result = $false
            }
        }
        else {
            Write-Fail -NoNewLine
            Write-Host ", No ApplicableUpdate File elements" -ForegroundColor White
            $result = $false
        }
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result -Data $zipFromManifest
    }

    if ($result) {
        $applicableMetadataList = [array]$sbeManifest.SelectNodes("//ApplicableUpdate/MetadataFile")
        $testName = "ApplicableMetadataFilePresent"
        $testDescription = "Testing SBE Metadata file matches an ApplicableUpdate Metadata element"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        if ($applicableMetadataList) {
            foreach ($file in $applicableMetadataList) {
                $potentialMetadataPath = Join-Path -Path $Path -ChildPath $file.Name
                if (Test-Path -Path $potentialMetadataPath -PathType Leaf) {
                    $metadataFromManifest = $potentialMetadataPath
                    Write-Pass -NoNewLine
                    Write-Host ", $($file.Name)" -ForegroundColor White
                }
            }
            if ($null -eq $metadataFromManifest) {
                Write-Fail
                $result = $false
            }
        }
        else {
            Write-Fail -NoNewLine
            Write-Host ", No ApplicableUpdate MetadataFile elements" -ForegroundColor White
            $result = $false
        }
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result -Data $metadataFromManifest
    }

    if ($result) {
        $testName = "ZipMatchesMetadata"
        $testDescription = "Testing SBE Zip and Metadata file naming convention same"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        $renamedZip = $zipFromManifest.Replace(".zip", ".xml")
        if ($renamedZip -eq $metadataFromManifest) {
            Write-Pass
        }
        else {
            Write-Fail 
            $result = $false
        }
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result -Data $zipFile.Name
    }

    $applicableUpdateXML = $null
    if ($result) {
        $testName = "FilesFromSameApplicableUpdate"
        $testDescription = "Testing SBE Zip and Metadata file from same ApplicableUpdate"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        $metadataName = Split-Path -Path $metadataFromManifest -Leaf
        $zipName = Split-Path -Path $zipFromManifest -Leaf
        $applicableToMetadataFile = $sbeManifest.SelectSingleNode("//ApplicableUpdate[MetadataFile/@Name='$metadataName']")
        $applicableToZipFile = $sbeManifest.SelectSingleNode("//ApplicableUpdate[File/@Name='$zipName']")
        if ($applicableToMetadataFile.OuterXML -eq $applicableToZipFile.OuterXML) {
            $applicableUpdateXML = $applicableToMetadataFile
            Write-Pass
        }
        else {
            Write-Fail 
            $result = $false
        }
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result
    }

    if ($result) {
        # Set root level XML results attributes so we can track which version of SBE we did validation on
        # since for a multi-entry manifest we will still only really validate the 1 <ApplicableUpdate> that matches the zip and xml
        Add-XmlRootAttribute -ResultsFile $ResultsFile -Name Publisher -Value $applicableUpdateXML.UpdateInfo.Publisher
        Add-XmlRootAttribute -ResultsFile $ResultsFile -Name Version -Value $applicableUpdateXML.UpdateInfo.Version

        # Test PackageHash is present
        $testName = "PackageHash"
        $testDescription = "Testing PackageHash is valid SHA256 hash"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        $packageHash = $applicableUpdateXML.UpdateInfo.PackageHash
        if ($packageHash) {
            if ($packageHash -match '[A-Fa-f0-9]{64}') {
                Write-Pass
            } else {
                Write-Fail -NoNewLine
                Write-Host ", PackageHash should be SHA256" -ForegroundColor White
                $result = $false
            }
            
        } else {
            Write-Fail -NoNewLine
            Write-Host ", PackageHash element missing from manifest" -ForegroundColor White
            $result = $false
        }
        # NOTE: This test intentionally not skippable
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result -Data $packageHash
    }

    if ($result) {
        $testName = "ApplicableUpdateFamily"
        $testDescription = "Testing ApplicableUpdateFamily is set"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        if ([System.String]::IsNullOrEmpty($applicableUpdateXML.Family)) {
            Write-Fail
            $result = $false
        }
        else {
            Write-Pass
            Add-XmlRootAttribute -ResultsFile $ResultsFile -Name Family -Value $applicableUpdateXML.Family
        }
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result -Data $applicableUpdateXML.Family.InnerText
    }

    # Test exactly one SBE_<Publisher>_...*.xml file exists
    if ($result) {
        $testName = "SingleMetadataXML"
        $testDescription = "Testing only one SBE_*.xml metadata file exists in $Path"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        if ($xmlFile = [array](Get-ChildItem -Path $Path -Filter 'SBE_*.xml' -File | Where-Object {$PSItem.Name -notlike "SBE_Discovery*"})) {
            if ($xmlFile.Count -eq 1) {
                Write-Pass -NoNewLine
                Write-Host ", $($xmlFile.Name)" -ForegroundColor White
            } else {
                Write-Fail -NoNewLine
                Write-Host ", multiple SBE_*.xml metadata files exist" -ForegroundColor White
                $result = $false
            }
        } else {
            Write-Fail -NoNewLine
            Write-Host ", no SBE_*.xml metadata files exist" -ForegroundColor White
            $result = $false
        }
        # NOTE: This test intentionally not skippable
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result -Data ($xmlFile.Name -join ",")
    }
    # Test exactly one *.zip file exists
    if ($result) {
        $testName = "SingleZIP"
        $testDescription = "Testing only one *.zip file exists in $Path"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        if ($zipFile = [array](Get-ChildItem -Path $Path -Filter '*.zip' -File)) {
            if ($zipFile.Count -eq 1) {
                Write-Pass -NoNewLine
                Write-Host ", $($zipFile.Name)" -ForegroundColor White
            } else {
                Write-Fail -NoNewLine
                Write-Host ", multiple *.zip files exist" -ForegroundColor White
                $result = $false
            }
        } else {
            Write-Fail -NoNewLine
            Write-Host ", no *.zip files exist" -ForegroundColor White
            $result = $false
        }
        # NOTE: This test intentionally not skippable
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result -Data ($zipFile.Name -join ",")
    }
    # Test SHA256 hash of zip file matches PackageHash
    if ($result) {
        $testName = "ZipHash"
        $testDescription = "Testing $($zipFile.Name) hash matches PackageHash"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        $zipHash = Get-FileHash -Path $zipFile.FullName -Algorithm SHA256
        if ($zipHash.Hash -eq $packageHash) {
            Write-Pass
        } else {
            Write-Fail
            $result = $false
        }
        # NOTE: This test intentionally not skippable
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result
    }
    # If specified, test that the package is Microsoft signed
    if ($result -and $MicrosoftSigned.IsPresent) {
        $result = Test-XMLSignature -Xml $sbeManifest -ResultsFile $ResultsFile -SkipTests $SkipTests
    }

    return $result
}

function Get-SBEPackageFiles {
    [CmdletBinding()]
    [OutputType([System.IO.FileInfo[]])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path
    )

    $packageFiles = @()
    Write-Host "Getting package files from '$($Path)'..." -ForegroundColor White
    $xmlFile = @(Get-ChildItem -Path $Path -Filter 'SBE_Discovery*.xml' -File)
    if ($xmlFile.Count -eq 1) {
        $packageFiles += $xmlFile[0]
    }

    $xmlFile = @(Get-ChildItem -Path $Path -Filter 'SBE_*.xml' -File | Where-Object {$PSItem.Name -notlike "SBE_Discovery*"})
    if ($xmlFile.Count -eq 1) {
        $packageFiles += $xmlFile[0]
    }

    $zipFile = @(Get-ChildItem -Path $Path -Filter '*.zip' -File)
    if ($zipFile.Count -eq 1) {
        $packageFiles += $zipFile[0]
    }

    return $packageFiles
}

function Invoke-FolderTest {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        $Item,
        [string]$Path,
        [int]$Level = 1
    )
    
    $folderPassed = $true
    [string]$thisPad = $pad*$Level
    $thisPath = Join-Path -Path $Path -ChildPath $Item.Name
    
    $testDescription = "Testing folder $($Item.Name) exists"
    $testName = "$($Item.Name) Folder Exists"
    Write-Host "$($thisPad)$testDescription... " -ForegroundColor White -NoNewLine
    
    if (Test-Path -Path $thisPath -PathType Container) {
        Write-Pass
        $parentExists = $true
    } else {
        if ($Item.Required -eq $true) {
            $parentExists = $false
            if ($parentRequired -eq $false) {
                Write-Warn -Text "[Missing]" -NoNewLine
                Write-Host ", Not Required" -ForegroundColor Gray
            } else {
                Write-Fail
                $folderPassed = $false
            }
        } else {
            $parentExists = $false
            Write-Warn -Text "[Missing]" -NoNewLine
            Write-Host ", Not Required" -ForegroundColor Gray
        }
        
        if ($testName -in $SkipTests) {
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Skip' -SkipResult $folderPassed
            $folderPassed = $true
        } else {
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $folderPassed
        }
        
        return $folderPassed
    }
    
    # Folder size check
    if (($null -ne $Item.MaxSizeGb) -and ($Item.MaxSizeGb -gt 0)) {
        $thisTestResult = $true
        $testDescription = "Testing folder $($Item.Name) size limit"
        $testName = "$($Item.Name) Folder Size Limit"
        Write-Host "$($thisPad)$testDescription... " -ForegroundColor White -NoNewLine
        
        [float]$thisSize = "{0:N2}" -f ((Get-ChildItem -Path $thisPath -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum/1Gb)
        if ($thisSize -gt [float]$Item.MaxSizeGb) {
            Write-Fail -NoNewLine
            Write-Host ", $($thisSize) Gb (max size $($Item.MaxSizeGb) Gb)"
            $folderPassed = $false
            $thisTestResult = $false
        } else {
            Write-Pass
        }
        
        if ($testName -in $SkipTests) {
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Skip' -SkipResult $thisTestResult
            $folderPassed = $true
        } else {
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $thisTestResult
        }
    }
    
    # Folder restrict contents check
    $thisTestResult = $true
    $testDescription = "Testing folder $($Item.Name) extra content"
    $testName = "$($Item.Name) Folder Extra Content"
    Write-Host "$($thisPad)$testDescription... " -ForegroundColor White -NoNewLine
    
    if ($Item.RestrictContent -ne 'Unrestricted') {
        if ($Item.Content.Count -gt 0) {
            $exclude = @()
            $Item.Content | Foreach-Object { $exclude += $PSItem.Name }
            $testPath = Join-Path -Path $Path -ChildPath $Item.Name
            $extra = @(Get-ChildItem -Path $testPath -Exclude $exclude)
            if ($extra.Count -gt 0) {
                if ($Item.RestrictContent -eq 'WarnOnly') {
                    Write-Warn
                    $extra.FullName | Foreach-Object { Write-Host "  $($thisPad)Extra Item : $($PSItem)" -ForegroundColor Gray }
                } else {
                    Write-Fail
                    $folderPassed = $false
                    $thisTestResult = $false
                    $extra.FullName | Foreach-Object { Write-Host "  $($thisPad)Extra Item : $($PSItem)" -ForegroundColor Gray }
                }
            } else {
                Write-Pass
            }
        }
    } else {
        # Check for empty folders in Unrestricted paths
        $subFolders = @(Get-ChildItem -Path $thisPath -Directory -Recurse -ErrorAction Stop)
        $emptyFolders = @()
        foreach ($folder in $subFolders) {
            if ((Get-ChildItem -Path $folder.FullName -File -Recurse).Count -eq 0) {
                $emptyFolders += $folder.FullName
            }
        }
        if ($emptyFolders.Count -eq 0) {
            Write-Pass -NoNewLine
            Write-Host ", Not Restricted" -ForegroundColor Gray
        } else {
            $folderPassed = $false
            $thisTestResult = $false
            Write-Fail -NoNewLine
            Write-Host ", Contains empty folders" -ForegroundColor Gray
            foreach ($item in $emptyFolders) {
                Write-Host "    $($pad)Empty Folder : $($item)" -ForegroundColor Gray
            }
        }
    }
    
    if ($testName -in $SkipTests) {
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Skip' -SkipResult $thisTestResult
        $folderPassed = $true
    } else {
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $thisTestResult -Data "$($Item.Name) result was $($thisTestResult), for $thisPath"
    }
    $thisTestResult = $null
    $testName = $null
    $testDescription = $null
    
    # Check content of the folder
    foreach ($obj in $Item.Content) {
        $res = Invoke-ContentTest -Item $obj -Path $thisPath -Level ($Level+1)
        if ($false -eq $res) {
            $folderPassed = $false
        }
    }
    
    return $folderPassed
}

function Invoke-FileTest {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        $Item,
        [string]$Path,
        [int]$Level = 1
    )
    
    [string]$isRequired = 'False'
    if ($Item.Required -eq 'WarnGenerated') {
        if ($mode -eq 'Validate') {
            [string]$isRequired = 'True'
        } else {
            [string]$isRequired = 'WarnGenerated'
        }
    } elseif ($Item.Required -eq $true) {
        [string]$isRequired = 'True'
    }
    
    [string]$thisPad = $pad*$Level
    $thisPath = Join-Path -Path $Path -ChildPath $Item.Name
    $thisTestResult = $true
    $testDescription = "Testing file $($Item.Name) exists"
    $testName = "$($Item.Name) File Exists"
    Write-Host "$($thisPad)$testDescription... " -ForegroundColor White -NoNewLine
    
    if (Test-Path -Path $thisPath -PathType Leaf) {
        $fileExist = $true
        if ($isRequired -eq 'WarnGenerated') {
            Write-Warn -NoNewLine
            Write-Host ", a new version of this file will be generated" -ForegroundColor White
        } else {
            Write-Pass
        }
    } else {
        if ($parentExists -eq $true -or $null -eq $parentExists) {
            if ($isRequired -eq 'True') {
                Write-Fail
                $thisTestResult = $false
                $fileExist = $false
            } else {
                Write-Warn -Text "[Missing]" -NoNewLine
                Write-Host ", Not Required" -ForegroundColor Gray
                $fileExist = $false
            }
        } else {
            Write-Warn -Text "[Missing]" -NoNewLine
            Write-Host ", Not Required" -ForegroundColor Gray
            $fileExist = $false
        }
    }
    
    if ($testName -in $SkipTests) {
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Skip' -SkipResult $thisTestResult
        $thisTestResult = $true
    } else {
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $thisTestResult
    }
    
    # If this is an XML file, test that it can be parsed
    if (($true -eq $fileExist) -and ([System.IO.Path]::GetExtension($thisPath) -eq ".xml")) {
        $testXmlResult = $true
        $testDescription = "Testing valid XML $($Item.Name)"
        $testName = "$($Item.Name) Valid XML"
        Write-Host "$($thisPad)$testDescription... " -ForegroundColor White -NoNewLine
        try {
            $script:xml = New-Object System.Xml.XmlDocument
            $xml.Load($thisPath)
            Write-Pass
        }
        catch {
            Write-Fail
            $testXmlResult = $false
        }
        finally {
            $thisTestResult = $testXmlResult
            if ($testName -in $SkipTests) {
                Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Skip' -SkipResult $testXmlResult
                $thisTestResult = $true
            } else {
                Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $testXmlResult
            }
        }
    }
    
    return $thisTestResult
}

function Get-FilesExist {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [string]$Path,
        [string[]]$Exclude
    )
    
    if ($Exclude.Count -gt 0) {
        $filesExist = @(Get-ChildItem -Path $Path -Exclude $Exclude -Recurse | Where-Object { $PSItem.PSIsContainer -eq $false })
    } else {
        $filesExist = @(Get-ChildItem -Path $Path -Recurse | Where-Object { $PSItem.PSIsContainer -eq $false })
    }
    if ($filesExist.Count -eq 0) {
        return $false
    } else {
        return $true
    }
}

function Get-SWBOMContent {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [string]$Path,
        [string[]]$Exclude
    )
    
    Write-Host "    Getting SW BOM for files under $Path..." -NoNewLine
    $rootPath = (Get-Item -Path $Path).FullName
    if ($Exclude.Count -gt 0) {
        $files = @(Get-ChildItem -Path $Path -Exclude $Exclude -Recurse | Where-Object { $PSItem.PSIsContainer -eq $false })
    } else {
        $files = @(Get-ChildItem -Path $Path -Recurse | Where-Object { $PSItem.PSIsContainer -eq $false })
    }
    $hashes = Get-FileHash -Algorithm SHA256 -Path $files.FullName
    $SWBOM = @()
    foreach ($entry in $hashes) {
        $relativePath = $entry.Path.replace("$rootPath\", "")
        $bomEntry = @{
            Name = $entry.Path | Split-Path -Leaf
            RelativePath = $relativePath
            Hash = $entry.Hash
        }
        $SWBOM += $bomEntry
    }
    Write-Host " Found $($SWBOM.Count) BOM entries"
    return $SWBOM
}

function Invoke-ContentTest {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        $Item,
        [string]$Path,
        [int]$Level = 1
    )
    
    $contentPassed = $true
    [string]$thisPad = $pad*$Level
    if ($null -ne $Item.CustomRules) {
        switch ($Item.CustomRules) {
            "CAU-Hotfix-Folder" {
                $cauHotfixTestResult = $true
                $folderList = @(Get-ChildItem -Path $Path -Directory | Where-Object { $PSItem.Name -match "^[0-9][0-9]-Hotfix" })
                foreach ($hotfixFolder in $folderList.Name) {
                    $thisDirOk = $true
                    $Item.Name = $hotfixFolder
                    $thisFolderPath = Join-Path -Path $Path -ChildPath $hotfixFolder
                    $res = Invoke-FolderTest -Item $Item -Path $Path -Level ($Level)
                    if ($false -eq $res) {
                        $thisDirOk = $false
                    } else {
                        # Check the folder contains at least one "payload" file
                        $thisTestResult = $true
                        $testDescription = "Testing payload file(s) exist in $($Item.Name)"
                        $testName = "$($Item.Name) CAU Payload Exists"
                        Write-Host "$($thisPad)$($pad)$testDescription... " -ForegroundColor White -NoNewLine
                        $excl = @('CAUArguments.xml','DefaultHotfixConfig.xml','PluginInfo.xml')
                        if ($false -eq (Get-FilesExist -Path $thisFolderPath -Exclude $excl)) {
                            $thisTestResult = $false
                            $thisDirOk = $thisDirOk -and $thisTestResult
                        }
                        $contentPassed = Write-Result -TestName $testName -TestDescription $testDescription -ThisTestResult $thisTestResult -SkipTests $SkipTests -ResultsFile $ResultsFile -ContentPassed $contentPassed
                    }
                    $testDescription = "Testing Cau Plugin Folder $($Item.Name)"
                    $testName = "$($Item.Name) CAU Folder Test"
                    Write-Host "$($thisPad)$($pad)$testDescription... " -ForegroundColor White -NoNewLine
                    $contentPassed = Write-Result -TestName $testName -TestDescription $testDescription -ThisTestResult $thisDirOk -SkipTests $SkipTests -ResultsFile $ResultsFile -ContentPassed $contentPassed
                }
                return $contentPassed
            }
            "CAU-Custom-Folder" {
                $folderList = @(Get-ChildItem -Path $Path -Directory | Where-Object { $PSItem.Name -match "^[0-9][0-9]-Custom" })
                $localPath = Split-Path -Path $Path -Parent
                foreach ($customFolder in $folderList.Name) {
                    $thisDirOk = $true
                    $Item.Name = $customFolder
                    $thisFolderPath = Join-Path -Path $Path -ChildPath $customFolder
                    $res = Invoke-FolderTest -Item $Item -Path $Path -Level ($Level)
                    if ($false -eq $res) {
                        $thisDirOk = $false
                    } else {
                        # Check the folder contains at least one "payload" file
                        $thisTestResult = $true
                        $testDescription = "Testing payload file(s) exist in $($Item.Name)"
                        $testName = "$($Item.Name) CAU Payload Exists"
                        Write-Host "$($thisPad)$($pad)$testDescription... " -ForegroundColor White -NoNewLine
                        $excl = @('CAUArguments.xml','DefaultHotfixConfig.xml','PluginInfo.xml')
                        if ($false -eq (Get-FilesExist -Path $thisFolderPath -Exclude $excl)) {
                            $thisTestResult = $false
                            $thisDirOk = $thisDirOk -and $thisTestResult
                        }
                        $contentPassed = Write-Result -TestName $testName -TestDescription $testDescription -ThisTestResult $thisTestResult -SkipTests $SkipTests -ResultsFile $ResultsFile -ContentPassed $contentPassed
                    }
                    $testDescription = "Testing Cau Plugin Folder $($Item.Name)"
                    $testName = "$($Item.Name) CAU Folder Test"
                    Write-Host "$($thisPad)$($pad)$testDescription... " -ForegroundColor White -NoNewLine
                    $contentPassed = Write-Result -TestName $testName -TestDescription $testDescription -ThisTestResult $thisDirOk -SkipTests $SkipTests -ResultsFile $ResultsFile -ContentPassed $contentPassed

                    if ($true -eq $thisTestResult) {
                        $cauArgFile = "$Path\$customFolder\CAUArguments.xml"
                        [xml]$cauArgXml = Get-Content -Path $cauArgFile -Raw
                        
                        # Validate CAUArguments file passes XML schema validation
                        $testXMLParams = @{
                            Path = (Split-Path -Path $cauArgFile -Parent)
                            FileName = (Split-Path -Path $cauArgFile -Leaf)
                            SchemaPath = (Join-Path -Path $PSScriptRoot -ChildPath 'CAUArguments.xsd')
                            Pad = "$($thisPad)$($pad)"
                        }
                        $thisTestResult = (Test-XML @testXMLParams -ResultsFile $ResultsFile -SkipTests $SkipTests)
                        if ($true -eq $thisTestResult) {
                            if ((-not [string]::IsNullOrWhiteSpace($cauArgXml.CAUArguments.UseMicrosoftASPluginFramework)) -and $cauArgXml.CAUArguments.UseMicrosoftASPluginFramework -eq "true") {
                                # UseMicrosoftASPluginFramework is True so PluginName must not be empty
                                $testDescription = "Testing $customFolder - CauPluginArguments PluginName is not empty"
                                $testName = $testDescription
                                Write-Host "$($thisPad)$($pad)$testDescription... " -ForegroundColor White -NoNewLine
                                if ([string]::IsNullOrWhiteSpace($cauArgXml.CAUArguments.CauPluginArguments.PluginName)) {
                                    $thisTestResult = $false
                                }
                                $contentPassed = Write-Result -TestName $testName -TestDescription $testDescription -ThisTestResult $thisTestResult -SkipTests $SkipTests -ResultsFile $ResultsFile -ContentPassed $contentPassed -ExtraData $cauArgXml.CAUArguments.CauPluginArguments.PluginName
                                if ($cauArgXml.CAUArguments.CauPluginArguments.PluginName -ne 'Microsoft.DriverUpdatePlugin') {
                                    # UseMicrosoftASPluginFramework is True, but not using Microsoft.DriverUpdatePlugin, so PluginAssembly must be used
                                    $testDescription = "Testing $customFolder - CauPluginArguments PluginAssembly is not empty"
                                    $testName = $testDescription
                                    $thisTestResult = $true
                                    Write-Host "$($thisPad)$($pad)$testDescription... " -ForegroundColor White -NoNewLine
                                    if ([string]::IsNullOrWhiteSpace($cauArgXml.CAUArguments.CauPluginArguments.PluginAssembly)) {
                                        $thisTestResult = $false
                                    }
                                    $contentPassed = Write-Result -TestName $testName -TestDescription $testDescription -ThisTestResult $thisTestResult -SkipTests $SkipTests -ResultsFile $ResultsFile -ContentPassed $contentPassed
                                    if ($true -eq $thisTestResult) {
                                        # Validate PluginAssembly starts with %SBELocalPath%
                                        $assembly = $cauArgXml.CAUArguments.CauPluginArguments.PluginAssembly
                                        $testDescription = "Testing $customFolder - CauPluginArguments PluginAssembly starts with %SBELocalPath%"
                                        $testName = $testDescription
                                        Write-Host "$($thisPad)$($pad)$testDescription... " -ForegroundColor White -NoNewLine
                                        if ($false -eq $assembly.StartsWith('%SBELocalPath%')) {
                                            $thisTestResult = $false                                           
                                        }
                                        $contentPassed = Write-Result -TestName $testName -TestDescription $testDescription -ThisTestResult $thisTestResult -SkipTests $SkipTests -ResultsFile $ResultsFile -ContentPassed $contentPassed -ExtraData $assembly
                                        if ($true -eq $thisTestResult) {
                                            # Validate PluginAssembly file exists
                                            $filePath = $assembly.Replace('%SBELocalPath%', $localPath)
                                            $testDescription = "Testing $customFolder - CauPluginArguments PluginAssembly '$($filePath)' exists"
                                            $testName = "Testing $customFolder - CauPluginArguments PluginAssembly '$($assembly)' exists"
                                            Write-Host "$($thisPad)$($pad)$testDescription... " -ForegroundColor White -NoNewLine
                                            if ($false -eq (Test-Path -Path $filePath)) {
                                                $thisTestResult = $false
                                            }
                                            $contentPassed = Write-Result -TestName $testName -TestDescription $testDescription -ThisTestResult $thisTestResult -SkipTests $SkipTests -ResultsFile $ResultsFile -ContentPassed $contentPassed
                                        }
                                    }
                                }
                                if ($cauArgXml.CAUArguments.CauPluginArguments.PluginName -eq 'Microsoft.DriverUpdatePlugin') {
                                    # Microsoft.DriverUpdatePlugin is specified so UseMicrosoftASPluginFramework must be set to True
                                    $testDescription = "Testing $customFolder - CAUArguments UseMicrosoftASPluginFramework is True"
                                    $testName = $testDescription
                                    $thisTestResult = $true
                                    Write-Host "$($thisPad)$($pad)$testDescription... " -ForegroundColor White -NoNewLine
                                    if ($cauArgXml.CAUArguments.UseMicrosoftASPluginFramework -ne "true") {
                                        $thisTestResult = $false
                                    }
                                    $contentPassed = Write-Result -TestName $testName -TestDescription $testDescription -ThisTestResult $thisTestResult -SkipTests $SkipTests -ResultsFile $ResultsFile -ContentPassed $contentPassed
        
                                    # Validate ConfigFile is not empty
                                    $cfgFile = $cauArgXml.CAUArguments.CauPluginArguments.ConfigFile
                                    $testDescription = "Testing $customFolder - CauPluginArguments ConfigFile is not empty"
                                    $testName = $testDescription
                                    $thisTestResult = $true
                                    Write-Host "$($thisPad)$($pad)$testDescription... " -ForegroundColor White -NoNewLine
                                    if ([string]::IsNullOrWhiteSpace($cfgFile)) {
                                        $thisTestResult = $false
                                    }
                                    $contentPassed = Write-Result -TestName $testName -TestDescription $testDescription -ThisTestResult $thisTestResult -SkipTests $SkipTests -ResultsFile $ResultsFile -ContentPassed $contentPassed

                                    if ($true -eq $thisTestResult) {
                                        # Validate ConfigFile starts with %SBELocalPath%
                                        $cfgFile = $cauArgXml.CAUArguments.CauPluginArguments.ConfigFile
                                        $testDescription = "Testing $customFolder - CauPluginArguments ConfigFile starts with %SBELocalPath%"
                                        $testName = $testDescription
                                        Write-Host "$($thisPad)$($pad)$testDescription... " -ForegroundColor White -NoNewLine
                                        if ($false -eq $cfgFile.StartsWith('%SBELocalPath%')) {
                                            $thisTestResult = $false
                                        }
                                        $contentPassed = Write-Result -TestName $testName -TestDescription $testDescription -ThisTestResult $thisTestResult -SkipTests $SkipTests -ResultsFile $ResultsFile -ContentPassed $contentPassed -ExtraData $cfgFile

                                        if ($true -eq $thisTestResult) {
                                            # Validate file specified by ConfigFile exists
                                            $cfgFilePath = $cfgFile.Replace('%SBELocalPath%', $localPath)
                                            $testDescription = "Testing $customFolder - CauPluginArguments ConfigFile '$($cfgFilePath)' exists"
                                            $testName = "Testing $customFolder - CauPluginArguments ConfigFile '$($cfgFile)' exists"
                                            Write-Host "$($thisPad)$($pad)$testDescription... " -ForegroundColor White -NoNewLine
                                            if ($false -eq (Test-Path -Path $cfgFilePath)) {
                                                $thisTestResult = $false
                                            }
                                            $contentPassed = Write-Result -TestName $testName -TestDescription $testDescription -ThisTestResult $thisTestResult -SkipTests $SkipTests -ResultsFile $ResultsFile -ContentPassed $contentPassed
                                        }
                                        if ($true -eq $thisTestResult) {
                                            # Validate file specified by ConfigFile passes XML schema validation
                                            $testXMLParams = @{
                                                Path = (Split-Path -Path $cfgFilePath -Parent)
                                                FileName = (Split-Path -Path $cfgFilePath -Leaf)
                                                SchemaPath = (Join-Path -Path $PSScriptRoot -ChildPath 'CAUConfigFile.xsd')
                                                Pad = "$($thisPad)$($pad)"
                                            }
                                            $thisTestResult = (Test-XML @testXMLParams -ResultsFile $ResultsFile -SkipTests $SkipTests)
                                        }
                                        if ($true -eq $thisTestResult) {
                                            # Validate contents of the ConfigFile
                                            [xml]$cfgFileXml = Get-Content -Path $cfgFilePath -Raw
                                            $usedID = @()
                                            $usedName = @()
                                            foreach ($component in $cfgFileXml.PlatformComponent.Components.Component) {
                                                # Validate FriendlyName value is unique - WARNING ONLY
                                                $testDescription = "Testing $customFolder - ConfigFile Component FriendlyName '$($component.FriendlyName)' is unique"
                                                $testName = $testDescription
                                                Write-Host "$($thisPad)$($pad)$testDescription... " -ForegroundColor White -NoNewLine
                                                if ($component.FriendlyName -in $usedName) {
                                                    #$thisTestResult = $true
                                                    Write-Warn -NoNewLine
                                                    Write-Host ", '$($component.FriendlyName)' has already been used" -ForegroundColor Gray
                                                    $testDescription = $testDescription + " '$($component.FriendlyName)'"
                                                } else {
                                                    Write-Pass
                                                    #$thisTestResult = $true
                                                    $usedName += $component.FriendlyName
                                                }
                                                # warning only test so don't write a result
                                                #$contentPassed = Write-Result -TestName $testName -TestDescription $testDescription -ThisTestResult $thisTestResult -SkipTests $SkipTests -ResultsFile $ResultsFile -ContentPassed $contentPassed

                                                # Validate ID GUIDs are unique
                                                $testDescription = "Testing $customFolder - ConfigFile Component ID is unique"
                                                $testName = $testDescription
                                                $thisTestResult = $true
                                                Write-Host "$($thisPad)$($pad)$testDescription... " -ForegroundColor White -NoNewLine
                                                $extraData = "$($component.ID)"
                                                if ($component.ID -in $usedID) {
                                                    $thisTestResult = $false
                                                    $extraData = "'$($component.ID)' has already been used"
                                                } else {
                                                    $usedID += $component.ID
                                                }
                                                $contentPassed = Write-Result -TestName $testName -TestDescription $testDescription -ThisTestResult $thisTestResult -SkipTests $SkipTests -ResultsFile $ResultsFile -ContentPassed $contentPassed -ExtraData $extraData

                                                # Validate ConfigFile - Each TargetPath starts with %SBELocalPath%
                                                $targetPath = $component.TargetPath
                                                $testDescription = "Testing $customFolder - ConfigFile TargetPath starts with %SBELocalPath%"
                                                $testName = $testDescription
                                                $thisTestResult = $true
                                                Write-Host "$($thisPad)$($pad)$testDescription... " -ForegroundColor White -NoNewLine
                                                if ($false -eq $targetPath.StartsWith('%SBELocalPath%')) {
                                                    $thisTestResult = $false
                                                }
                                                $contentPassed = Write-Result -TestName $testName -TestDescription $testDescription -ThisTestResult $thisTestResult -SkipTests $SkipTests -ResultsFile $ResultsFile -ContentPassed $contentPassed -ExtraData $targetPath

                                                if ($true -eq $thisTestResult) {
                                                    # Validate ConfigFile - Each inf file specified by TargetPath should exist
                                                    $targetFilePath = $targetPath.Replace('%SBELocalPath%', $localPath)
                                                    $testDescription = "Testing $customFolder - ConfigFile '$($targetFilePath)' exists"
                                                    $testName = "Testing $customFolder - ConfigFile '$($targetPath)' exists"
                                                    Write-Host "$($thisPad)$($pad)$testDescription... " -ForegroundColor White -NoNewLine
                                                    if ($false -eq (Test-Path -Path $targetFilePath)) {
                                                        $thisTestResult = $false
                                                    }
                                                    $contentPassed = Write-Result -TestName $testName -TestDescription $testDescription -ThisTestResult $thisTestResult -SkipTests $SkipTests -ResultsFile $ResultsFile -ContentPassed $contentPassed

                                                    if ($true -eq $thisTestResult) {
                                                        # Validate ConfigFile - Each TargetVersion specified should exist in the specified TargetPath inf
                                                        $infName = Split-Path -Path $targetFilePath -Leaf
                                                        $testDescription = "Testing $customFolder - ConfigFile TargetFile '$($infName)' contains version matching '$($component.TargetVersion)'"
                                                        $testName = $testDescription
                                                        Write-Host "$($thisPad)$($pad)$testDescription... " -ForegroundColor White -NoNewLine
                                                        [array]$infContent = Get-Content -Path $targetFilePath
                                                        if ($true -eq ([string]::IsNullOrEmpty($infContent -match $component.TargetVersion))) {
                                                            $thisTestResult = $false
                                                        }
                                                        $contentPassed = Write-Result -TestName $testName -TestDescription $testDescription -ThisTestResult $thisTestResult -SkipTests $SkipTests -ResultsFile $ResultsFile -ContentPassed $contentPassed
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            } else {
                                # Not using the MicrosoftASPluginFramework, so CAUPluginName cannot be empty
                                $testDescription = "Testing $customFolder - CAUArguments CAUPluginName is not empty"
                                $testName = $testDescription
                                Write-Host "$($thisPad)$($pad)$testDescription... " -ForegroundColor White -NoNewLine
                                if ([string]::IsNullOrWhiteSpace($cauArgXml.CAUArguments.CAUPluginName)) {
                                    $thisTestResult = $false
                                    $contentPassed = $false
                                    Write-Fail
                                } else {
                                    Write-Pass -NoNewline
                                    Write-Host ", $($cauArgXml.CAUArguments.CAUPluginName)" -ForegroundColor Gray
                                    $thisTestResult = $true
                                }
                                if ($testName -in $SkipTests) {
                                    Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Skip' -SkipResult $thisTestResult
                                    $thisTestResult = $true
                                    $contentPassed = $true
                                } else {
                                    Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $thisTestResult
                                }
                            }
                        }
                    }
                }
                return $contentPassed
            }
            "CAU-Hotfix-Arguments" {
                # Custom test for CAUArguments.xml only Timeout should change
                $res = Invoke-FileTest -Item $Item -Path $Path -Level ($Level)
                if ($null -ne $xml) {
                    # Test CauPluginName is Microsoft.HotfixPlugin
                    $cauPluginNameTest = $true
                    $testDescription = "Testing CauPluginName is Microsoft.HotfixPlugin"
                    $testName = "$($Item.Name) CauPluginName"
                    Write-Host "$($thisPad)$testDescription... " -ForegroundColor White -NoNewLine
                    if ($xml.CAUArguments.CauPluginName -eq "Microsoft.HotfixPlugin") {
                        Write-Pass
                    } else {
                        Write-Fail -NoNewLine
                        Write-Host ", $($xml.CAUArguments.CauPluginName)" -ForegroundColor White
                        $cauPluginNameTest = $false
                    }
                    if ($testName -in $SkipTests) {
                        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Skip' -SkipResult $cauPluginNameTest
                        $cauPluginNameTest = $true
                    } else {
                        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $cauPluginNameTest
                    }
                    # Test HotfixInstallerTimeout value is an integer
                    $testDescription = "Testing HotfixInstallerTimeoutMinutes is integer"
                    $testName = "$($Item.Name) HotfixInstallerTimeoutMinutes"
                    Write-Host "$($thisPad)$testDescription... " -ForegroundColor White -NoNewLine
                    $hotfixTimeout = $xml.CAUArguments.CauPluginArguments.HotfixInstallerTimeoutMinutes
                    $isInteger = try { ([convert]::ToInt32($hotfixTimeout) -eq $hotfixTimeout) } catch { $false }
                    if ($true -eq $isInteger) {
                        Write-Pass
                        $cauTimeoutTest = $true
                    } else {
                        Write-Fail -NoNewLine
                        Write-Host ", $($hotfixTimeout)"
                        $cauTimeoutTest = $false
                    }
                    $script:xml = $null
                    if ($testName -in $SkipTests) {
                        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Skip' -SkipResult $cauTimeoutTest
                        $cauTimeoutTest = $true
                    } else {
                        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $cauTimeoutTest
                    }
                }
                return ($cauPluginNameTest -and $cauTimeoutTest)
            }
        }
    } else {
        if ($Item.Type -eq "Folder") {
            if ($Item.Required -eq $true) {
                $parentRequired = $true
            } else {
                $parentRequired = $false
            }
            $res = Invoke-FolderTest -Item $Item -Path $Path -Level $Level
            if ($false -eq $res) {
                $contentPassed = $false
            }
        } elseif ($Item.Type -eq "File") {
            $res = Invoke-FileTest -Item $Item -Path $Path -Level $Level
            if ($false -eq $res) {
                $contentPassed = $false
            }
            $xml = $null
        } else {
            Write-Host "ERROR: Unknown Type '$($Item.Type)" -ForegroundColor Red
        }
    }
    return $contentPassed
}

function Get-SBESourceContent {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Version
    )
    $contentFilePath = Join-Path -Path $PSScriptRoot -ChildPath ('SBESourceContent_' + ([System.Version]$Version).Major + '.' + ([System.Version]$Version).Minor + '.json')
    if (-not(Test-Path -Path $contentFilePath)) {
        throw "Get-SBESourceContent : Unable to find file '$($contentFilePath)'"
    }
    $content = Get-Content -Path $contentFilePath -Raw | ConvertFrom-Json
    return $content
}

function Get-SBEPowershellModules {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Version
    )
    $contentFilePath = Join-Path -Path $PSScriptRoot -ChildPath ('SBEPowershellModules_' + ([System.Version]$Version).Major + '.' + ([System.Version]$Version).Minor + '.json')
    if (-not(Test-Path -Path $contentFilePath)) {
        throw "Unable to find file '$($contentFilePath)'"
    }
    $content = Get-Content -Path $contentFilePath -Raw | ConvertFrom-Json
    return $content
}

function Test-SBEContent {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,
        
        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,
        
        [System.String[]]
        $SkipTests
    )

    $startErrorCount = $Error.Count
    try {
        $testDescription = "Validating SBE content in $($Path)"
        Write-Host "$testDescription... " -ForegroundColor White

        $content = Get-SBESourceContent -Version $Version
        $script:pad = '  '
        $script:sbeContentPassed = $true

        foreach ($obj in $content.Root) {
            $res = Invoke-ContentTest -Item $obj -Path $Path -Level 1
            if ($false -eq $res) {
                $script:sbeContentPassed = $false
            }
        }

        # Check for extra items in the root folder
        $rootContentTest = $true
        $testDescription = "Test for extra items in SBE root folder"
        $testName = "SBE root folder extra contents"
        Write-Host "$($pad)$testDescription... " -ForegroundColor White -NoNewLine
        
        $allowedRootContent = @($content.Root.Name)
        $rootContent = @((Get-ChildItem -Path $Path).Name)    
        $extraContent = @()
        foreach ($item in $rootContent) {
            if ($allowedRootContent -notcontains $item) {
                $extraContent += $item
            }
        }
        if ($extraContent.Count -eq 0) {
            Write-Pass
        } else {
            Write-Fail
            $script:sbeContentPassed = $false
            $rootContentTest = $false
            foreach ($item in $extraContent) {
                Write-Host "  $($pad)Extra Item : $($item)" -ForegroundColor Gray
            }
        }

        if ($testName -in $SkipTests) {
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Skip' -SkipResult $rootContentTest
            $script:sbeContentPassed = $true
        } else {
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $rootContentTest
        }

        # Handle non-terminating errors
        if ($Error.Count -gt $startErrorCount) {
            $script:sbeContentPassed = $false
        }
        return $script:sbeContentPassed
    }
    catch {
        throw $PSItem
    }
}

function Invoke-SBEModuleTest {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        $ModuleInfoFromJson,

        [Parameter(Mandatory = $true)]
        [System.Version]
        $Version
    )
    
    $moduleResult = $true
    $pad = '  '
    try {
        Get-Module -Name $ModuleInfoFromJson.Name | Remove-Module -Force -Verbose:$false
    }
    catch {
        Write-Host "$($pad)Error : Unable to remove imported module $($ModuleInfoFromJson.Name)" -ForegroundColor Red
        $moduleResult = ($moduleResult -and $false)
    }
    if ($false -eq $moduleResult) {
        return $false
    }
    try {
        # Test required module files exist
        $thisPath = Join-Path -Path $Path -ChildPath $ModuleInfoFromJson.Path
        $testDescription = "Testing $($thisPath) exists"
        $testName = "$($thisPath) Module Exists"
        Write-Host "$($pad)$testDescription... " -ForegroundColor White -NoNewLine
        if (Test-Path -Path $thisPath) {
            Write-Pass
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $moduleResult
        } else {
            Write-Fail -NoNewLine
            $testData = "Module file could not be found at '$($thisPath)'"
            Write-Host ", $testData" -ForegroundColor White
            $moduleResult = ($moduleResult -and $false)
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $moduleResult -Data $testData
            throw $testData
        }
        $moduleFolder = (Join-Path -Path $Path -ChildPath (Split-Path -Path $ModuleInfoFromJson.Path -Parent))
        if ($ModuleInfoFromJson.OtherRequiredFiles) {
            foreach ($modFile in $ModuleInfoFromJson.OtherRequiredFiles) {
                $thisPath = Join-Path -Path $moduleFolder -ChildPath $modFile.Name
                $testDescription = "Testing $($thisPath) exists"
                $testName = "$($thisPath) Module Exists"
                Write-Host "$($pad)$testDescription... " -ForegroundColor White -NoNewLine
                if (Test-Path -Path $thisPath) {
                    Write-Pass
                    Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $moduleResult
                } else {
                    Write-Fail -NoNewLine
                    $testData = "Module file could not be found at '$($thisPath)'"
                    Write-Host ", $testData" -ForegroundColor White
                    $moduleResult = ($moduleResult -and $false)
                    Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $moduleResult -Data $testData
                    throw $testData
                }
            }
        }
        
        # Test Import-Module
        Push-Location -Path $moduleFolder
        $moduleFile = (Split-Path -Path $ModuleInfoFromJson.Path -Leaf)
        $testDescription = "Testing $($ModuleInfoFromJson.Name) can be imported"
        $testName = "$($ModuleInfoFromJson.Name) Can Import"
        Write-Host "$($pad)$testDescription... " -ForegroundColor White -NoNewLine
        try {
            $Error.Clear()
            Import-Module ".\$moduleFile" -Force -Verbose:$false -ErrorAction Stop 2>$null 3>$null 6>$null | Out-Null
            if ($Error.Count -ne 0) { throw $Error }
        }
        catch {
            Write-Fail -NoNewLine
            $testData = $PSItem.Exception.Message
            Write-Host ", $testData" -ForegroundColor White
            $moduleResult = ($moduleResult -and $false)
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $moduleResult -Data $testData
        }
        if ($false -eq $moduleResult) {
            throw "Module failed to import"
        }
        $thisModule = @(Get-Module -Name $ModuleInfoFromJson.Name)
        if ($thisModule.Count -eq 0) {
            Write-Fail
            $moduleResult = ($moduleResult -and $false)
            throw "Module could not be found after importing"
        } else {
            if ($thisModule.Count -eq 1) {
                Write-Pass
            } else {
                Write-Fail
                $moduleResult = ($moduleResult -and $false)
                throw "Multiple instances of this module are loaded"
            }
        }
        if ($ModuleInfoFromJson.Name -eq "SolutionExtension") {
            # Read Tags from PSD1 to build the required functions list
            $requiredFunctions = @()
            $abnormalTags = @()
            # Test required functions are exported for specified CapabilityTags
            $thisPad = ($pad*2)
            $testDescription = "Testing $($ModuleInfoFromJson.Name) has Tags defined in PSD1 file"
            $testName = "$($ModuleInfoFromJson.Name) Module Tags defined"
            Write-Host "$($thisPad)$testDescription... " -ForegroundColor White -NoNewLine
            $moduleData = Import-PowerShellDataFile -Path (Join-Path -Path $moduleFolder -ChildPath $moduleFile)
            if ($null -ne $moduleData.PrivateData.PSData.Tags) {
                $moduleTags = @($moduleData.PrivateData.PSData.Tags)
                $global:AdvancedCapabilityTags = $moduleTags
                if ($Version -ge [System.Version]"5.0") {
                    # Version 5.0 must support OrchestratedSBEUpdate, DownloadConnector, and HealthServiceIntegration tags
                    if (($moduleTags -notcontains 'OrchestratedSBEUpdate') -or
                        ($moduleTags -notcontains 'DownloadConnector') -or
                        ($moduleTags -notcontains 'HealthServiceIntegration')) {
                        Write-Fail -NoNewLine
                        $testData = "Module Tags must include 'OrchestratedSBEUpdate', 'DownloadConnector', and 'HealthServiceIntegration'"
                        Write-Host ", $testData" -ForegroundColor White
                        $moduleResult = ($moduleResult -and $false)
                    }
                }
                else {
                    Write-Pass
                }
                # since there are tags, check each one to see if it's functions are implemented
                foreach ($item in $moduleTags) {
                    $thisScenario = $ModuleInfoFromJson.CapabilityTags | Where-Object Name -eq $item
                    if ($null -ne $thisScenario) {
                        foreach ($reqItem in $thisScenario.RequiredFunctions) {
                            if ($requiredFunctions -notcontains $reqItem) {
                                $requiredFunctions += @($reqItem)
                            }
                        }
                    }
                    else {
                        # Normally, every supported tag should have a scenario defined in the version specific SBEPowershellModules.json file
                        $abnormalTags += $item
                    }
                }
            } else {
                Write-Fail -NoNewLine
                $testData = "Module data file does not have PrivateData.PSData.Tags defined or it is commented out"
                Write-Host ", $testData" -ForegroundColor White
                $moduleResult = ($moduleResult -and $false)
            }
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $moduleResult -Data $testData

            if ([System.Version]$Version -ge [System.Version]"4.2" ) {
                # Must have either BasicSBEUpdate or OrchestratedSBEUpdate tag, but not both
                $testDescription = "Testing $($ModuleInfoFromJson.Name) has Tags indicate Basic or Orchestrated SBEUpdate"
                $testName = "$($ModuleInfoFromJson.Name) Module Tags Basic vs Orchestrated"
                $basicTestResult = $true
                Write-Host "$($thisPad)$testDescription... " -ForegroundColor White -NoNewLine
                if ($global:AdvancedCapabilityTags -contains 'BasicSBEUpdate' -and 
                    $global:AdvancedCapabilityTags -contains 'OrchestratedSBEUpdate') {
                    Write-Fail -NoNewLine
                    $testData = "Module Tags cannot contain both 'BasicSBEUpdate' and 'OrchestratedSBEUpdate'"
                    Write-Host ", $testData" -ForegroundColor White
                    $basicTestResult = $false
                } elseif ($global:AdvancedCapabilityTags -contains 'BasicSBEUpdate') {
                    Write-Pass
                } elseif ($global:AdvancedCapabilityTags -contains 'OrchestratedSBEUpdate') {
                    Write-Pass
                } else {
                    Write-Fail -NoNewLine
                    $testData = "Module Tags must contain either 'BasicSBEUpdate' or 'OrchestratedSBEUpdate'"
                }
                $moduleResult = ($moduleResult -and $basicTestResult)
                Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $basicTestResult -Data $testData
            }

            # fail if we get unexpected tags
            $testDescription = "Testing $($ModuleInfoFromJson.Name) Tags are valid"
            $testName = "$($ModuleInfoFromJson.Name) Module Tags valid"
            $normalTags = $true
            Write-Host "$($thisPad)$testDescription... " -ForegroundColor White -NoNewLine
            if ($abnormalTags.Count -gt 0) {
                Write-Fail -NoNewLine
                $testData = "Unexpected Tags in psd1 file: $($abnormalTags -join ', ')"
                Write-Host ", $testData" -ForegroundColor White
                $normalTags = $false
            } else {
                Write-Pass
            }
            $moduleResult = ($moduleResult -and $normalTags)
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $normalTags -Data $testData
            
            # Test required functions have been exported
            if ($requiredFunctions.Count -gt 0) {
                [string[]]$missingFunctions = @()
                $exportedFunctionNames = @((($thisModule.ExportedCommands).Get_Values() | Where-Object CommandType -eq "Function").Name)
                $thisPad = ($pad*2)
                foreach ($function in $requiredFunctions) {
                    $functionFound = $true
                    $testDescription = "Testing $($function) function has been exported"
                    $testName = "$($function) Has Been Exported"
                    Write-Host "$($thisPad)$testDescription... " -ForegroundColor White -NoNewLine
                    if ($exportedFunctionNames -contains $function) {
                        Write-Pass
                        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $functionFound
                    } else {
                        Write-Fail
                        $functionFound = $false
                        
                        if ($testName -in $SkipTests) {
                            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Skip' -SkipResult $functionFound
                        } else {
                            $missingFunctions += $function
                            $moduleResult = ($moduleResult -and $false)
                            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $functionFound
                        }
                    }
                    # TODO : in the future do we want to check each function for required parameter names and/or return types ?
                }
                <# We can bring this back if needed, but we already have the more specific "missing fuction X" complaints above
                if ($missingFunctions.Count -gt 0) {
                    $testDescription = "Testing required functions have been exported for $($ModuleInfoFromJson.Name)"
                    $testName = "$($ModuleInfoFromJson.Name) Required Functions"
                    $moduleResult = ($moduleResult -and $false)
                    Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $moduleResult
                }
                #>
            } else {
                Write-Host "$($thisPad)No required functions have been defined for $($ModuleInfoFromJson.Name)" -NoNewLine -ForegroundColor Gray
            }
        }
    }
    catch {
        $testData = "Failure : $($PSItem.Exception.Message)"
        Write-Host "$($pad) $testData" -ForegroundColor Red
        # Add result for interrupted test
        if ($testName -in $SkipTests) {
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Skip' -SkipResult $moduleResult -Data $testData
            $moduleResult = $true
        } else {
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $moduleResult -Data $testData
        }
        Get-Module -Name $ModuleInfoFromJson.Name | Remove-Module -Force -Verbose:$false
        $moduleResult = ($moduleResult -and $false)    
    }
    finally {
        Pop-Location
        Get-Module -Name $ModuleInfoFromJson.Name | Remove-Module -Force -Verbose:$false    
    }
    return $moduleResult
}

function Test-SBEPowershellModules {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,
        
        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [Parameter(Mandatory = $true)]
        [System.Version]
        $Version,

        [System.String[]]
        $SkipTests
    )
    
    $content = Get-SBEPowershellModules -Version $Version
    $pad = '  '
    $testModulesPassed = $true
    foreach ($ModuleInfoFromJson in $content.Module) {
        Write-Host "Testing required Powershell Module $($ModuleInfoFromJson.Name)..." -ForegroundColor White
        $thisModulePassed = Invoke-SBEModuleTest -ModuleInfoFromJson $ModuleInfoFromJson -Version $Version
        $testModulesPassed = ($testModulesPassed -and $thisModulePassed)
    }
    return $testModulesPassed
}

function New-TempFolder {
    [CmdletBinding()]
    [OutputType([System.String])]
    Param (
    )

    $tempFolder = New-TemporaryFile
    Remove-Item -Path $tempFolder
    $null = New-Item -Path $tempFolder -ItemType Directory

    return $tempFolder
}

function Expand-SBEPackage {
    [CmdletBinding()]
    [OutputType([System.String])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.IO.FileInfo[]]
        $Files
    )

    $zipFile = $Files | Where-Object {$PSItem.Extension -eq '.zip'}
    # Validating zip file is safe
    $oemExtractionFolder = New-TempFolder
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zipCheck = [System.IO.Compression.ZipFile]::OpenRead($zipFile.FullName)
    $badEntries = @()
    foreach ($entry in $zipCheck.Entries) {
        $destFilePath = Join-Path -Path $oemExtractionFolder -ChildPath $entry.FullName
        try {
            $resolvedPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($destFilePath)
        }
        catch {
            $resolvedPath = "BAD_FILE_PATH"
        }
        if (!$resolvedPath.StartsWith($oemExtractionFolder)) {
            $badEntries += $entry
        }
    }
    $zipCheck.Dispose()
    if ($badEntries.Count -gt 0) {
        $badFiles = $badEntries.FullName -join ","
        throw "SBE zip '$($zipFile.FullName)' contains one or more potentially unsafe entries '$badFiles'."
    }
    
    Write-Host "Expanding $($zipFile.FullName) to $oemExtractionFolder... " -ForegroundColor White
    Expand-Archive -Path $zipFile.FullName -DestinationPath $oemExtractionFolder

    return $oemExtractionFolder
}

function Test-ValidCAUPluginsFolder {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [ValidateSet('Failed','Warning')]
        [System.String]
        $Type = 'Warning',

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [System.String[]]
        $SkipTests
    )

    $result = $true

    $testName = "Valid CAUPlugins Source Folder"
    $testDescription = "Testing valid CAUPlugins source folder '$($Path)'"
    
    if (-not(Test-Path -Path $Path)) {
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        Write-Pass -NoNewLine
        Write-Host ", CAUPlugins folder does not exist / is not implemented"
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result
    }
    elseif ($global:AdvancedCapabilityTags -contains "BasicSBEUpdate") {
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        Write-Warn -NoNewLine
        Write-Host ", CAUPlugins folder exists for a Basic SBE (skipping plugin validations because we will fail separately based on unexpected CAUPlugins dir)" -ForegroundColor Yellow
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result
    } else {
        $itemList = @(Get-ChildItem -Path $Path)
        if ($itemList.Count -eq 0) {
            Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
            Write-Pass -NoNewLine
            Write-Host ", CAUPlugins folder is empty / is not implemented"
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result
        }
        else {
            Write-Host "  $testDescription... " -ForegroundColor White
            
            $testDescription = "Required CAUPlugins content exists"
            Write-Host "    $testDescription... " -ForegroundColor White
            
            $fileList = $itemList | Where-Object PSIsContainer -eq $false
            $dirList = $itemList | Where-Object PSIsContainer -eq $true
            # If any files exist, these are required
            $requiredFiles = @('PostUpdateScript.ps1','PreUpdateScript.ps1')
            $fileExistsResult = $true
            foreach ($file in $requiredFiles) {
                $testDescription = "$file exists"
                Write-Host "      $testDescription... " -ForegroundColor White -NoNewLine
                if ($fileList.Name -contains $file) {
                    Write-Pass
                    Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $true
                }
                else {
                    if ($testName -in $SkipTests) {
                        Write-Warn
                        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Skip' -SkipResult $fail
                    } else {
                        Write-Fail
                        $result = $result -and $false
                        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $fail
                        
                    }
                }
            }

            # If any files exist, we should warn if CAUParametersOverride.xml doesn't set ForcePauseAndDrain to true
            $testDescription = "CAUParametersOverride.xml exists and sets ForcePauseAndDrain to true"
            Write-Host "      $testDescription... " -ForegroundColor White -NoNewLine
            $cauParamFile = $fileList | Where-Object Name -eq 'CAUParameterOverride.xml'
            $forceDrainResult = $true
            if ($cauParamFile) {
                $testData = ""
                $xml = [xml](Get-Content -Path $cauParamFile.FullName)
                $pauseAndDrain = $xml.CAUParameters.SelectSingleNode("//CAUParameter[@Name='ForcePauseAndDrain']")
                if ($null -eq $pauseAndDrain -or $pauseAndDrain.Value -ne 'True') {
                    if ($AllowDrainAfterInstall.IsPresent) {
                        Write-Warn -NoNewLine
                    }
                    else {
                        $forceDrainResult = $false
                        Write-Fail -NoNewLine
                    }
                    $testData = "Not using ForcePauseAndDrain allows CAU Plugins to install with active workloads on the node!" 
                    Write-Host ", $testData" -ForegroundColor White                
                } else {
                    Write-Pass
                    
                }
                $result = $result -and $forceDrainResult
                Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $forceDrainResult -Data $testData
            }

            # If a PluginInfo.xml file exists, it must have DisplayName and Description elements
            $pluginInfoFileList = Get-ChildItem -Path $Path -Filter 'PluginInfo.xml' -Recurse -File
            foreach ($pluginInfoFile in $pluginInfoFileList) {
                $testName = "$($pluginInfoFile.FullName) is valid"
                $pluginInfoResult = $true
                $testDescription = "$($pluginInfoFile.FullName) has non-empty DisplayName, Description, or KbArticle elements"
                Write-Host "      $testDescription... " -ForegroundColor White -NoNewLine
                $xml = [xml](Get-Content -Path $pluginInfoFile.FullName)
                $displayName = $xml.SBECauPluginInfo.DisplayName
                $description = $xml.SBECauPluginInfo.Description
                $kbArticle = $xml.SBECauPluginInfo.KbArticle
                if ([string]::IsNullOrWhiteSpace($displayName) -or [string]::IsNullOrWhiteSpace($description) -or [string]::IsNullOrWhiteSpace($kbArticle)) {
                    Write-Fail -NoNewLine
                    $pluginInfoResult = $false
                }
                else {
                    Write-Pass -NoNewLine
                }
                $result = $result -and $pluginInfoResult
                Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $pluginInfoResult
            }

            # If any files exist, at least one ##-Custom or ##-Hotfix folder must exist
            $testDescription = "At least one ##-Custom or ##-Hotfix folder exists"
            Write-Host "      $testDescription... " -ForegroundColor White -NoNewLine
            $validFolder = @($dirList | Where-Object Name -match "^[0-9]{2}-Custom$|^[0-9]{2}-Hotfix$")
            $validFolderResult = $true
            if ($validFolder.Count -eq 0) {
                Write-Fail
                $validFolderResult = $false
                if ($testName -in $SkipTests) {
                    Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Skip' -SkipResult $validFolderResult
                    $validFolderResult = $true
                } else {
                    Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $validFolderResult
                }
            }
            else {
                Write-Pass -NoNewLine
                Write-Host ", $($validFolder -join ", ")"
                Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $validFolderResult
            }
            $result = $result -and $validFolderResult
            
            # Warn if extra content is found
            Write-Host "    Check for extra content... " -ForegroundColor White
            $allowedFiles = $requiredFiles
            $allowedFiles += 'CAUParameterOverride.xml'
            foreach ($item in $fileList) {
                if ($allowedFiles -notcontains $item.Name) {
                    Write-Host "      Warning, extra content found: " -ForegroundColor Yellow -NoNewLine
                    Write-Host $item.Name
                }
            }
            foreach ($item in $dirList) {
                if ($item.Name -notmatch "^[0-9]{2}-Custom$|^[0-9]{2}-Hotfix$") {
                    Write-Host "      Warning, extra content found: " -ForegroundColor Yellow -NoNewLine
                    Write-Host $item.Name
                }
            }
        }
    }
    
    return $result
}

function Test-UnwantedContent {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [Parameter(Mandatory = $true)]
        [System.String]
        $RelativePath,

        [Parameter(Mandatory = $true)]
        [System.String[]]
        $Exclude,

        [ValidateSet('Failed','Warning')]
        [System.String]
        $Type = 'Failed',

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [System.String[]]
        $SkipTests
    )

    $result = $true

    $testName = "$RelativePath Unwanted Content"
    $testDescription = "Testing for unwanted content in '$($RelativePath)'"

    $reportPassed = $true
    $itemList = @(Get-ChildItem -Path (Join-Path -Path $Path -ChildPath $RelativePath) -Exclude $Exclude)
    if ($itemList.Count -gt 0) {
        foreach ($item in $itemList) {
            $reportExtra = $true
            if (($item.PSIsContainer -eq $true) -and ($Exclude -contains $item.FullName)) {
                $filesFound = @(Get-ChildItem -Path $item.FullName -Recurse | Where-Object { $Exclude -notcontains $PSItem.FullName })
                if ($filesFound.Count -eq 0) {
                    $reportExtra = $false
                }
            }
            if ($true -eq $reportExtra) {
                $reportPassed = $false
                Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
                switch ($Type) {
                    'Failed' {
                        if ($testName -in $SkipTests) {
                            Write-Warn -NoNewLine
                            Write-Host ", failed but skipped" -NoNewLine
                        } else {
                            Write-Fail -NoNewLine
                            $result = $false
                        }
                    }
                    'Warning' {
                        Write-Warn -NoNewLine
                    }
                }
                if ($item.PSIsContainer -eq $true) {
                    $filesFound = @(Get-ChildItem -Path $item.FullName -Recurse | Where-Object { $Exclude -notcontains $PSItem.FullName })
                    if (($Exclude -contains $item.FullName) -and ($filesFound.Count -gt 0)) {
                        Write-Host ", extra content found in folder... '$($item.FullName)'"
                    } else {
                        Write-Host ", extra folder found... '$($item.FullName)'"
                    }
                    foreach ($file in $filesFound) {
                        if (-not($file.FullName -in $Exclude)) {
                            Write-Host "     Extra Item : '$($file.FullName)'" -ForegroundColor Gray
                        }
                    }
                } else {
                    Write-Host ", extra file found... '$($item.Name)'" -ForegroundColor Gray
                }
            }
        }
    }
    if ($true -eq $reportPassed) {
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        Write-Pass
    }

    if ($testName -in $SkipTests) {
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Skip' -SkipResult $result
        $result = $true
    } else {
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result
    }

    return $result
}

function Test-PowerShellValid {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [System.String]
        $RelativePath,

        [System.String]
        $FileName,

        [System.String]
        $Thumbprint,

        [Switch]
        $MicrosoftSigned,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [System.String[]]
        $SkipTests
    )

    $testPath,$testName = Get-TestVariables -Path $Path -RelativePath $RelativePath -FileName $FileName -FullPath:$FullPath
    $testDescription = "Testing $testName is valid PowerShell"
    $testName = "$testName Valid PowerShell"

    Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
    if ((Get-Item -Path $testPath).Length -gt 0) {
        try {
            $content = Get-Content -Path $testPath
            $errors = $null
            $null = [System.Management.Automation.PSParser]::Tokenize($content, [ref]$errors)
            $result = $errors.Count -eq 0
        } catch {
            $result = $false
        }

        if ($result) {
            Write-Pass
        } else {
            if ($testName -in $SkipTests) {
                Write-Warn -NoNewLine
                Write-Host ", failed but skipped"
            } else {
                Write-Fail
            }
        }

        if ($testName -in $SkipTests) {
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Skip' -SkipResult $result
            $result = $true
        } else {
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result
        }
    } else {
        $result = $true
        Write-Warn -NoNewLine
        Write-Host ", 0-byte file"
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Skip' -SkipResult $false
    }

    return $result
}

function Test-PowerShellFile {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [System.String]
        $RelativePath,

        [System.String]
        $FileName,

        [System.String]
        $Thumbprint,

        [Switch]
        $MicrosoftSigned,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [System.String[]]
        $SkipTests
    )

    $result = Test-PowerShellValid @PSBoundParameters
    if ($result) {
        $result = Test-Signed @PSBoundParameters
    }

    return $result
}

function Get-IniFile {
    [CmdletBinding()]
    [OutputType([System.Collections.Hashtable])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path
    )

    $ini = @{}
    switch -File $Path {
        {($PSItem -notlike ';*') -and ($PSItem -notlike ':*') -and ($PSItem -like '`[*`]*')} {
            $section = $PSItem.Trim('[ ]')
            $ini[$section] = @{}
        }
        {($PSItem -notlike ';*') -and ($PSItem -notlike ':*') -and ($PSItem -like '*=*')} {
            if (!($section)) {
                $section = "No-Section"
                $ini[$section] = @{}
            }
            $name = $PSItem.Split('=')[0].Trim()
            $value = $PSItem.Substring($PSItem.IndexOf('=') + 1).Trim()
            $ini[$section][$name] = $value
        }
        {($PSItem -notlike '`[*`]*') -and ($PSItem -notlike '*=*') -and ($PSItem -notlike ';*') -and ($PSItem -notlike ':*') -and ($PSItem -notmatch '^$|^\s+$')} {
            if (!($section)) {
                $section = "No-Section"
                $ini[$section] = @{}
            }
            if (-not $ini[$section]["No-Name"]) {
                $ini[$section]["No-Name"] = @($PSItem)
            } else {
                $ini[$section]["No-Name"] += @($PSItem)
            }
        }
    }

    return $ini
}

function Test-Metadata {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [Parameter(Mandatory = $true)]
        [System.String]
        $SchemaFile,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [System.String[]]
        $SkipTests
    )

    $result = $true

    $testXMLParams = @{
        Path = (Split-Path -Path $Path -Parent)
        Filename = (Split-Path -Path $Path -Leaf)
        SchemaPath = (Join-Path -Path $PSScriptRoot -ChildPath $SchemaFile)
    }
    $result = Test-XML @testXMLParams -ResultsFile $ResultsFile -SkipTests $SkipTests

    return $result
}

function Test-MetadataVersion {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.Version]
        $Version,

        [Parameter(Mandatory = $true)]
        [System.Version]
        $MinOEMVersionRequired,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [System.String[]]
        $SkipTests
    )

    $result = $true

    $testName = "MetadataVersion"
    $testDescription = "Testing Version is newer than MinOEMVersionRequired"

    Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
    if ([System.Version]$Version -gt [System.Version]$MinOEMVersionRequired) {
        Write-Pass
    } else {
        Write-Fail
        $result = $false
    }

    # NOTE: This test intentionally not skippable.
    Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result

    return $result
}

function Test-MetadataMinVersion {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.Version]
        $Version,

        [Parameter(Mandatory = $true)]
        [System.Version]
        $MinVersionRequired,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [System.String[]]
        $SkipTests
    )

    $result = $true

    # TODO: Remove ?? This appears to be dead code from hub. I don't think the SBE manifest supports a MinVersionRequired as a whole (it only supports it for singular solution lines)
    $testName = "MetadataMinVersion"
    $testDescription = "Testing MinVersionRequired is appropriate for Version"
    $testData = ""
    [string]$thisVersion = "$($Version.Major).$($Version.Minor)"
    Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine

    switch ($thisVersion) {
        "4.0" {
            $stableVersion = "1.0.0.0"
            if ($MinVersionRequired -ge [System.Version]$stableVersion) {
                Write-Pass
            } else {
                Write-Fail -NoNewLine
                $testData = "MinVersionRequired must be at least $stableVersion for Version $($thisVersion) packages"
                Write-Host ", $testData" -ForegroundColor White
                $result = $false
            }
        }
        default {
            Write-Pass
        }
    }

    # NOTE: This test intentionally not skippable.
    Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result -Data $testData

    return $result
}

function Test-ManifestVersionSpecificRules {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $ManifestPath,
        
        [Parameter(Mandatory = $true)]
        [System.Version]
        $Version,

        [Parameter(Mandatory = $true)]
        [System.String]
        $Family,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [System.String[]]
        $SkipTests
    )

    $overallResult = $true
    $majorMinor = "$($Version.Major).$($Version.Minor)"
    $overallData = @()

    try {
        $manifestXML = Import-Xml -Path $ManifestPath
        
        # find the entry for this build so we can validate it
        $result = $true
        $testName = "Match$($Version)-$($Family)ManifestEntry"
        $testDescription = "SBE Manifest contains $Version $Family update"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        $applicableUpdate = $manifestXML.SelectSingleNode("//ApplicableUpdate[@Version='$($Version.ToString())' and @Family='$Family']")
        if ($null -eq $applicableUpdate) {
            Write-Fail -NoNewLine
            $testData = "Unable to locate Version $Version / Family $Family <ApplicableUpdate> in manifest."
            Write-Host ", $testData" -ForegroundColor White
            $result = $false
        }
        else {
            Write-Pass
        }
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result -Data $testData
        if ($true -ne $result) {
            throw "Missing matching ApplicableUpdate - halting validation."
        }
        $applicableUpdateXML = [xml]($applicableUpdate.OuterXML)

        if ($Version.Major -eq "4" -and $Version.Minor -eq "2") {
            # TODO: Add tests specific to 4.2.x SBE here...
        }

        # Note: version 4.2 and higher requirements for solution versions supported are implemented in Test-MinMaxSolutionVersion function (not here)

        if ($Version.Major -eq "4" -and $Version.Minor -eq "1") {
            $testName = "Requires-4.1-Capable-SolutionUpdate"
            $testDescription = "Assure Applicable update build supports 4.1 SBE"
            Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine

            $supportedScenariosXML = $applicableUpdateXML.ApplicableUpdate.ValidatedConfigurations

            if ($null -eq $supportedScenariosXML -or [System.String]::IsNullOrEmpty($supportedScenariosXML.InnerXml) -or ($supportedScenariosXML.SelectNodes("//Package")).Count -eq 0) {
                Write-Warn -NoNewLine
                Write-Host ", appears to be a Draft SBE with no RequiredPackages specified yet (can't do test)."
                Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result "skip" -Data "draft build"
            }
            else {

                $solutionVersionList = $applicableUpdateXML.SelectNodes("//ApplicableUpdate/ValidatedConfigurations/RequiredPackages/Package[@Type='Solution']")
                $solutionUpdateIssues = @()
                foreach ($solutionVersion in $solutionVersionList) {
                    $minVersionFor4_1 = "10.2311.0.9"
                    if ((($solutionVersion.Version).StartsWith("10.2311.0") -or ($solutionVersion.Version).StartsWith("10.2311.*")) -and ([System.String]::IsNullOrEmpty($solutionVersion.MinVersionRequired) -or [System.Version]($solutionVersion.MinVersionRequired) -lt [System.Version]"$minVersionFor4_1")) {
                        $solutionUpdateIssues += "2311 solution version doesn't set MinVersionRequired attribute: $($solutionVersion.outerXML)"
                        $result = $false
                    }
                    <#  This used to make sense, but is not confusing since we have moved to 11.x and newer versions.  This is now covered by Test-MinMaxSolutionVersion instead.
                    elseif ([System.Version](($solutionVersion.Version).replace("*","0") -replace("^\d+\.", "0.")) -lt "0.2311.0.0" -and ([System.String]::IsNullOrEmpty($solutionVersion.MinVersionRequired) -or [System.Version]($solutionVersion.MinVersionRequired) -lt [System.Version]"$minVersionFor4_1")) { 
                        $solutionUpdateIssues += "SBE 4.1 solution can't support less than 2311: $($solutionVersion.outerXML)"
                        $result = $false
                    }
                    #>
                }
                if ($true -eq $result) {
                    Write-Pass
                }
                else {
                    Write-Fail -NoNewLine
                    $combinedData = ("    - " + ($solutionUpdateIssues -join "`n    - "))
                    Write-Host "$combinedData" -ForegroundColor White
                    Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result -Data $combinedData
                    throw "Solution update(s) specified are incompatible with SBE 4.1. Only $minVersionFOr4_1 and higher solution updates are supported (use MinVersionRequired to support '10.2311.*' or '10.2311.0.*')."
                }
                # Should only get here for success case
                Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result
            }
        }

        $requiredFieldPathList = @()
        $unusedFieldPathList = @("UpdateInfo/LicenseUri", "UpdateInfo/Copyright", "PartnerProperties", "CredentialList")
        if ($Version -gt [System.Version]"4.1.0.0") {
            $requiredFieldPathList = @("UpdateInfo/LicenseUri", "UpdateInfo/Copyright", "PartnerProperties", "CredentialList")   
            $unusedFieldPathList = @()
        }
        foreach ($fieldPath in $requiredFieldPathList) {
            $result = $true
            $testName = "RequiredSBE$($majorMinor)Fields-$fieldPath"
            $testDescription = "SBE Manifest contains $fieldPath element"
            Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
            [array]$matches = $applicableUpdateXML.SelectNodes("//ApplicableUpdate/$fieldPath")
            if ($matches.Count -eq 1 -and ![System.String]::IsNullOrWhiteSpace($matches[0].InnerXml)) {
                Write-Pass
            }
            else {
                Write-Fail -NoNewLine
                $testData = "ApplicableUpdate/$fieldPath element is missing or has whitespace only value"
                Write-Host ", $testData" -ForegroundColor White
                $result = $false
                $overallResult = $false
                if ($overallData -notcontains "Missing one or more required fields") {
                    $overallData += "Missing one or more required fields"
                }
            }
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result -Data $testData
        }
        foreach ($fieldPath in $unusedFieldPathList) {
            $result = $true
            $testName = "ContainsUnusedFieldForSBE$($majorMinor)-$fieldPath"
            $testDescription = "SBE Manifest does not contain unused $fieldPath element"
            Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
            [array]$matches = $applicableUpdate.SelectNodes("//$fieldPath")
            if ($matches.Count -ge 1 ) {
                Write-Warn -NoNewLine
                $testData = "ApplicableUpdate/$fieldPath element included - SBE $majorMinor packages ignore this element."
                Write-Host ", $testData" -ForegroundColor White
                $result = "Skip"
                if ($overallResult) {
                    $overallResult = "Skip"
                }
                if ($overallData -notcontains "Includes one or more unused fields") {
                    $overallData += "Includes one or more unused fields"
                }
            }
            else {
                Write-Pass
            }
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result -Data $testData
        }
        
        if ($Version -gt [System.Version]"4.1.0.0") {
            [array]$matches = $applicableUpdate.SelectNodes("//PartnerProperties")
            $partnerPropertiesJSON = $matches[0].InnerText
            $schemaPath = (Join-Path -Path $PSScriptRoot -ChildPath 'propertySchema.json')
            if ([System.String]::IsNullOrWhiteSpace($partnerPropertiesJSON)) {
                $testName = "Validate JSON contents of PartnerProperties"
                $testDescription = "$testName using $schemaPath"
                Write-Host "  $testDescription... " -ForegroundColor White -NoNewline
                Write-Warn -Text "[Skipped]"
                $validSchema = "Skip"
                Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $validSchema
            }
            else {
                $validSchema,$errorMessage = Test-JsonSchema -JsonData $partnerPropertiesJSON -SchemaPath $schemaPath -FriendlyName "PartnerProperties" -Pad "  "
                if ($false -eq $validSchema) {
                    $overallResult = $false
                }
                if ($null -ne $errorMessage) {
                    $overallData += "ERROR: $($errorMessage)"
                }
            }
        }
    }
    catch {
        $overallResult = $false
        Write-Host "Caught exception - $($PSItem.Exception.Message)"
        $overallData += "ERROR: $($PSItem.Exception.Message)"

    }
    $testName = "ManifestVersionSpecificRules"
    $testDescription = "SBE Manifest aligns with $majorMinor SBE required format"

    Write-Host "  $testDescription... " -ForegroundColor White -NoNewline
    if ($true -eq $overallResult) {
        Write-Pass
    }
    elseif ($overallResult -eq "Skip") {
        Write-Warn -NoNewLine
        $combinedData = ("    - " + ($overallData -join "`n    - "))
        Write-Host "$combinedData" -ForegroundColor Yellow
    }
    else {
        Write-Fail
        $combinedData = ("    - " + ($overallData -join "`n    - "))
        Write-Host "$combinedData" -ForegroundColor Red
    }
    Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $overallResult -Data ($overallData -join ", ")
    return $overallResult
}

function Test-MetadataVersionFormat {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.Version]
        $Version,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [System.String[]]
        $SkipTests
    )

    $result = $true
    $testName = "MetadataVersionFormat"
    $testDescription = "Testing Version $Version is in the required format"

    Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
    $allowedVersion = ("$($Version.Major).$($Version.Minor)" -in @("4.0","4.1","4.2","5.0"))

    [int]$currMonth = Get-Date -Format MM
    [int]$currYear = Get-Date -Format yy
    # Create list of allowed values for build - current, previous, and next months
    $validBuildList = @([string]"{0:d2}{1:d2}" -f $currYear,$currMonth)
    switch ($currMonth) {
        1 {
            $validBuildList += ([string]"{0:d2}12" -f ($currYear - 1))
            $validBuildList += ([string]"{0:d2}{1:d2}" -f $currYear,($currMonth + 1))
        }
        12 {
            $validBuildList += ([string]"{0:d2}{1:d2}" -f $currYear,($currMonth - 1))
            $validBuildList += ([string]"{0:d2}01" -f ($currYear + 1))
        }
        default {
            $validBuildList += ([string]"{0:d2}{1:d2}" -f $currYear,($currMonth - 1))
            $validBuildList += ([string]"{0:d2}{1:d2}" -f $currYear,($currMonth + 1))
        }
    }
    if ($allowedVersion -and
        ($Version.Build.ToString().Length -eq 4) -and
        ($Version.Build.ToString() -in $validBuildList) -and
        ($Version.Revision -ge 1)
       ) {
        Write-Pass
    } else {
        $result = $false
        if ($testName -in $SkipTests) {
            # If this is being skipped for hotfix, version format should still be valid and prior to current
            Write-Warn -NoNewLine
            Write-Host ", failed but skipped"
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Skip' -SkipResult $result
            $result = $true
        } else {
            Write-Fail
            if ($true -ne $allowedVersion) {
                [string]$badVer = "$($Version.Major).$($Version.Minor)"
                Write-Host "  ERROR: Version '$($badVer)' is not support by this version of this script." -ForegroundColor Red
            }
            if ($Version.Build.ToString().Length -ne 4) {
                Write-Host "  ERROR: Version 'Build' value must be 4 digits." -ForegroundColor Red
            }
            if (-not($Version.Build.ToString() -in $validBuildList)) {
                Write-Host "  ERROR: Version 'Build' value must based on the release date in the YYMM format and be within 1 month of the current date." -ForegroundColor Red
            }
            if ($Version.Revision -lt 1) {
                Write-Host "  ERROR: Version 'Revision' value must be greater than zero." -ForegroundColor Red
            }
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result
        }
    }

    return $result
}

function Test-CustomActionPlan {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [System.String[]]
        $SkipTests
    )

    $result = $true

    $result = (Test-XML -Path $Path -Filename 'CustomActionPlan.xml' -ResultsFile $ResultsFile -SkipTests $SkipTests) -and $result
    $customActionPlanPath = Join-Path -Path $Path -ChildPath 'CustomActionPlan.xml'
    if ($customActionPlan = Import-Xml -Path $customActionPlanPath) {

        $testName = 'CustomActionPlan Action'
        $testDescription = 'Testing CustomActionPlan Action is SolutionBuilderExtensionUpdate'

        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        if (-not [System.String]::IsNullOrEmpty($customActionPlan.SelectSingleNode("/Action[@Name='SolutionBuilderExtensionUpdate']"))) {
            Write-Pass
        } else {
            Write-Fail
            $result = $false
        }

        # NOTE: This test intentionally not skippable.
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result

        # We used to have a single step action plan, but starting with 2311 things were re-organized and it is now a 3 step plan.
        # Currently we require the new plan - this means an SBE built with the old toolkit may fail
        $testName = 'CustomActionPlan StepsCount'
        $testDescription = 'Testing CustomActionPlan Steps count is 1'

        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        if ($customActionPlan.SelectNodes("//Steps").Count -eq 1) {
            Write-Pass
        } else {
            Write-Fail
            $result = $false
        }

        # NOTE: This test intentionally not skippable.
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result

        $testName = 'CustomActionPlan StepsStepCount'
        $testDescription = 'Testing CustomActionPlan Steps/Step count is 3'

        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        if ($customActionPlan.SelectNodes("//Steps/Step").Count -eq 3) {
            Write-Pass
        } else {
            Write-Fail -NoNewLine
            Write-Host ", Confirm you are using latest SBE Toolkit to build SBE."
            $result = $false
        }

        # NOTE: This test intentionally not skippable.
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result

        $testName = 'CustomActionPlan StepsStepTaskCount'
        $testDescription = 'Testing CustomActionPlan Steps/Step/Task count is 3'

        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        if ($customActionPlan.SelectNodes("//Steps/Step/Task").Count -eq 3) {
            Write-Pass
        } else {
            Write-Fail -NoNewLine
            Write-Host ", Confirm you are using latest SBE Toolkit to build SBE."
            $result = $false
        }

        # NOTE: This test intentionally not skippable.
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result

        $tasklist = @('[SBE] Initialize Solution Update', $ACTIONPLANNAME, '[SBE] Complete Solution Update')
        foreach ($task in $taskList) {
            $testName = "CustomActionPlan-ActionType-$task"
            $testDescription = "Testing CustomActionPlan contains ActionType: $task"

            Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
            $taskXML = $customActionPlan.SelectNodes("//Steps/Step/Task[@RolePath='SBE']")
            if ($TaskXML.ActionType -contains $task) {
                Write-Pass
            } else {
                Write-Fail -NoNewLine
                Write-Host " , '$task' is ActionType missing"
                $result = $false
            }

            # NOTE: This test intentionally not skippable.
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result
        }

    } else {
        $result = $false
    }

    return $result
}

function Test-StorageDisks {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [Parameter(Mandatory = $true)]
        [System.String]
        $RelativePath,

        [Parameter(Mandatory = $true)]
        [System.String]
        $FileName,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [System.String[]]
        $SkipTests,

        [Switch]
        $Test
    )

    $result = $true
    $driveFirmwareBin = @()

    # Test schema.
    $testXMLParams = @{
        Path = $Path
        RelativePath = $RelativePath
        FileName = $FileName
        SchemaPath = (Join-Path -Path $PSScriptRoot -ChildPath 'StorageDisks.xsd')
    }
    $result = (Test-XML @testXMLParams -ResultsFile $ResultsFile -SkipTests $SkipTests) -and $result

    if ($result) {
        # Additional tests for StorageDisks*.xml
        $storageDisksXml = Import-XML -Path (Join-Path -Path $Path -ChildPath (Join-Path -Path $RelativePath -ChildPath $FileName))

        # Test that a default Components element exists.
        $null,$testPath = Get-TestVariables -Path $Path -RelativePath $RelativePath -FileName $FileName
        $testDescription = "Testing $testPath has exactly one default Components element"
        $testName = "$testPath DefaultComponents"

        Write-Host "    $testDescription... " -ForegroundColor White -NoNewLine
        $components = $storageDisksXml.SelectNodes("//Components[not(@Model)]")
        if ($components.Count -eq 1) {
            Write-Pass
            $testResult = $true
        } else {
            Write-Fail
            $testResult = $false
        }

        # NOTE: This test intentionally not skippable.
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $testResult
        $result = $testResult -and $result

        # Test that any model specific Components elements are unique.
        $componentModels = $storageDisksXml.SelectNodes("//Components[@Model!='']").Model | Sort-Object -Unique
        foreach ($componentModel in $componentModels) {
            $testDescription = "Testing $testPath has exactly one $componentModel Components element"
            $testName = "$testPath ${componentModel}Components"

            Write-Host "    $testDescription... " -ForegroundColor White -NoNewLine
            $components = $storageDisksXml.SelectNodes("//Components[@Model='$componentModel']")
            if ($components.Count -eq 1) {
                Write-Pass
                $testResult = $true
            } else {
                Write-Fail
                $testResult = $false
            }

            # NOTE: This test intentionally not skippable.
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $testResult
            $result = $testResult -and $result
        }

        # Tests for each Components element.
        foreach ($component in $storageDisksXml.SelectNodes("//Components")) {
            $componentModel = 'Default'
            if ($null -ne $component.Model) {
                $componentModel = $component.Model
            }
            if ($componentModel -eq 'Default') {
                $allDisks = $storageDisksXml.SelectNodes("//Components[not(@Model)]/Disks/Disk")
                $disks = $storageDisksXml.SelectNodes("//Components[not(@Model)]/Disks/Disk[Manufacturer!='' and Model!='']")
                $cacheDisks = $storageDisksXml.SelectNodes("//Components[not(@Model)]/Cache/CacheDisk[Manufacturer!='' and Model!='']")
                $cachelessDisks = $storageDisksXml.SelectNodes("//Components[not(@Model)]/Cacheless/CachelessDisk[Manufacturer!='' and Model!='']")
            } else {
                $allDisks = $storageDisksXml.SelectNodes("//Components[@Model='$componentModel']/Disks/Disk")
                $disks = $storageDisksXml.SelectNodes("//Components[@Model='$componentModel']/Disks/Disk[Manufacturer!='' and Model!='']")
                $cacheDisks = $storageDisksXml.SelectNodes("//Components[@Model='$componentModel']/Cache/CacheDisk[Manufacturer!='' and Model!='']")
                $cachelessDisks = $storageDisksXml.SelectNodes("//Components[@Model='$componentModel']/Cacheless/CachelessDisk[Manufacturer!='' and Model!='']")
            }

            # Get disk info and test that there are no duplicate Make/Model disks.
            $diskDuplicates = @()
            $serverDisks = @()
            $wildcardTargetFirmware = $false
            $wildcardAllowedFirmware = $false
            foreach ($disk in $allDisks) {
                $testName = "${componentModel}Disk"
                $testDescription = "Getting data for $FileName $componentModel disk $($disk.Manufacturer) $($disk.Model)"
                Write-Host "    $testDescription... " -ForegroundColor White -NoNewLine

                $diskAttributes = @('Disk')
                if (-not [System.String]::IsNullOrEmpty($component.SelectNodes("//Cache/CacheDisk[Manufacturer='$($disk.Manufacturer)' and Model='$($disk.Model)']"))) {
                    $diskAttributes += ('CacheDisk')
                }
                if (-not [System.String]::IsNullOrEmpty($component.SelectNodes("//Cacheless/CachelessDisk[Manufacturer='$($disk.Manufacturer)' and Model='$($disk.Model)']"))) {
                    $diskAttributes += ('CachelessDisk')
                }

                $testData = ""
                if ($disk.AllowedFirmware.Version) {
                    $testData += "AllowedFirmware = @($($disk.AllowedFirmware.Version -join ',')),"
                }
                $testData += "Attributes = @($($diskAttributes -join ','))"
                if ($disk.TargetFirmware) {
                    $testData += ", TargetFirmwareVersion = $($disk.TargetFirmware.Version), BinaryPath = $($disk.TargetFirmware.BinaryPath)"
                }
                Write-Host $testData
                Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Info' -Data $testData
                $script:disks += [PSCustomObject]@{Configuration = ([System.IO.Path]::GetFileNameWithoutExtension($FileName));Manufacturer = $disk.Manufacturer;Model = $disk.Model;AllowedFirmware = @($disk.AllowedFirmware.Version);Attributes = $diskAttributes}

                if ($null -eq $disk.Manufacturer) {
                    $mfg = "NOT_SPECIFIED"
                } else {
                    $mfg = $disk.Manufacturer
                }
                if ($null -eq $disk.Model) {
                    $mdl = "NOT_SPECIFIED"
                } else {
                    $mdl = $disk.Model
                }
                $thisDisk = @{Manufacturer=$mfg;Model=$mdl}
                if ($null -eq ($serverDisks | Where-Object { $PSItem.Manufacturer -eq $mfg -and $PSItem.Model -eq $mdl })) {
                    $serverDisks += $thisDisk
                } else {
                    $diskDuplicates += $thisDisk
                }
                # Wildcard values for both Manufacturer and Model should not be allowed if TargetFirmware is specified
                [bool]$mfgWildcard = ($disk.Manufacturer -eq '.*' -or $disk.Manufacturer -eq '*' -or [string]::IsNullOrWhiteSpace($disk.Manufacturer))
                [bool]$mdlWildcard = ($disk.Model -eq '.*' -or $disk.Model -eq '*' -or [string]::IsNullOrWhiteSpace($disk.Model))
                if ($true -eq $mfgWildcard -and $true -eq $mdlWildcard) {
                    if (($disk.TargetFirmware) -and (($disk.TargetFirmware.Version) -and ([int]($disk.TargetFirmware.Version).Length -ne 0))) {
                        $wildcardTargetFirmware = $true
                    }
                    if (($disk.AllowedFirmware) -and ($disk.AllowedFirmware.Version)) {
                        foreach ($ver in $disk.AllowedFirmware.Version) {
                            if ([int]$ver.Length -ne 0) {
                                $wildcardAllowedFirmware = $true
                            }
                        }
                    }
                }
            }
            
            $testName = "${componentModel}DuplicateDisk"
            if ($componentModel -eq "Default") {
                $msgComponent = '<Component>'
            } else {
                $msgComponent = '<Component Model="' + $componentModel + '">'
            }
            $testDescription = $msgComponent + ' does not contain duplicate <Disk> entries'
            Write-Host "    $testDescription... " -ForegroundColor White -NoNewLine
            if ($diskDuplicates.Count -eq 0) {
                Write-Pass
                $testResult = $true
            } else {
                Write-Fail
                $testResult = $false
                foreach ($item in $diskDuplicates) {
                    Write-Host "      Duplicate Disk found - Manufacturer: '$($item.Manufacturer)', Model: '$($item.Model)'"
                }
            }
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $testResult
            $result = $testResult -and $result

            $testName = "${componentModel}WildcardTargetFirmware"
            if ($componentModel -eq "Default") {
                $msgComponent = '<Component>'
            } else {
                $msgComponent = '<Component Model="' + $componentModel + '">'
            }
            $testDescription = $msgComponent + ' does not contain wildcard Disk Manufacturer/Model with TargetFirmware Version specified'
            Write-Host "    $testDescription... " -ForegroundColor White -NoNewLine
            if ($false -eq $wildcardTargetFirmware) {
                Write-Pass
                $testResult = $true
            } else {
                Write-Fail
                $testResult = $false
            }
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $testResult
            $result = $testResult -and $result
            
            $testName = "${componentModel}WildcardAllowedFirmware"
            if ($componentModel -eq "Default") {
                $msgComponent = '<Component>'
            } else {
                $msgComponent = '<Component Model="' + $componentModel + '">'
            }
            $testDescription = $msgComponent + ' does not contain wildcard Disk Manufacturer/Model with AllowedFirmware Version specified'
            Write-Host "    $testDescription... " -ForegroundColor White -NoNewLine
            if ($false -eq $wildcardAllowedFirmware) {
                Write-Pass
                $testResult = $true
            } else {
                Write-Fail
                $testResult = $false
            }
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $testResult
            $result = $testResult -and $result

            # Test that Cache and Cacheless disks are also listed in Disks
            foreach ($type in @('Cache','Cacheless')) {
                foreach ($disk in (Get-Variable -Name "${type}Disks" -ValueOnly)) {
                    $testName = "${componentModel}${type}Disk"
                    $testDescription = "Testing that $FileName $componentModel $type disk $($disk.Manufacturer) $($disk.Model) is listed as a disk"

                    Write-Host "    $testDescription... " -ForegroundColor White -NoNewLine
                    if (-not [System.String]::IsNullOrEmpty($storageDisksXml.SelectSingleNode("//Disks/Disk[Manufacturer='$($disk.Manufacturer)' and Model='$($disk.Model)']"))) {
                        Write-Pass
                        $testResult = $true
                    } else {
                        Write-Fail
                        $testResult = $false
                    }

                    # NOTE: This test intentionally not skippable.
                    Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $testResult
                    $result = $testResult -and $result
                }
            }
        }

        # Test that TestData element is not present - skip this test when building internal CI update packages.
        if (-not $Test.IsPresent) {
            $null,$testPath = Get-TestVariables -Path $Path -RelativePath $RelativePath -FileName $FileName
            $testName = "$testPath TestData"
            $testDescription = "Testing that $testName element is not present"

            Write-Host "    $testDescription... " -ForegroundColor White -NoNewLine
            if ([System.String]::IsNullOrEmpty($storageDisksXml.SelectSingleNode("//TestData"))) {
                Write-Pass
                $testResult = $true
            } else {
                Write-Fail
                $testResult = $false
            }

            # NOTE: This test intentionally not skippable.
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $testResult
            $result = $testResult -and $result
        }

        # Test binary paths.
        if ($targetFirmwareNodes = $storageDisksXml.SelectNodes("//Disk[TargetFirmware[Version!='' and BinaryPath!='']]")) {
            $alreadyTestedPaths = @{}
            $binaryPaths = $targetFirmwareNodes.TargetFirmware.BinaryPath
            $binarySize = 0
            foreach ($binaryPath in $binaryPaths) {
                $testResult = Test-BinaryPath -Path $binaryPath -ExpectedRootPath 'DriveFirmware' -ResultsFile $ResultsFile -SkipTests $SkipTests
                if ($testResult) {
                    $binFileName = (Split-Path $binaryPath -Leaf)
                    $testResult = (Test-Exists -Path $Path -RelativePath (Split-Path $binaryPath -Parent) -FileName $binFileName -ResultsFile $ResultsFile -SkipTests $SkipTests) -and $testResult
                    if ($true -eq $testResult -and $null -eq $alreadyTestedPaths[$binaryPath]) {
                        # Add this file to the Exclude list for allowed content
                        $addFile = (Join-Path -Path $Path -ChildPath $binaryPath)
                        $driveFirmwareBin += $addFile
                        # Add this file's parent, grandparent, ... folder hierarchy to the Exclude list for allowed content
                        $driveFirmwareRootPath = (Join-Path -Path $Path -ChildPath 'DriveFirmware')
                        $thisPath = $addFile
                        $done = $false
                        while ($false -eq $done) {
                            $addFolder = Split-Path $thisPath -Parent
                            if ($addFolder -eq $driveFirmwareRootPath) {
                                $done = $true
                            } elseif ($driveFirmwareBin -notcontains $addFolder) {
                                $driveFirmwareBin += $addFolder
                            }
                            $thisPath = $addFolder
                        }
                    }
                }
                # Add the binary file size to total size.
                if ($testResult -and $null -eq $alreadyTestedPaths[$binaryPath]) {
                    $binarySize += (Get-Item -Path (Join-Path -Path $Path -ChildPath $binaryPath)).Length
                    $alreadyTestedPaths[$binaryPath] = $true
                }
                $result = $testResult -and $result
            }

            # Test total binary size.
            $null,$testPath = Get-TestVariables -Path $Path -RelativePath $RelativePath -FileName $FileName
            $testName = "$testPath BinarySize"
            $testDescription = "Testing $testName is less than 1GB"

            Write-Host "    $testDescription... " -ForegroundColor White -NoNewLine
            $testResult = $binarySize -le 1GB
            if ($testResult) {
                Write-Pass
            } else {
                Write-Fail
                $result = $false
            }

            # NOTE: This test intentionally not skippable.
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $testResult -Data $binarySize
        }
    }

    # Check for extra files in DriverFirmware folder
    $driveFirmwarePath = (Join-Path -Path $Path -ChildPath 'DriveFirmware')
    if (Test-Path -Path $driveFirmwarePath) {
        if ($driveFirmwareBin.Count -eq 0) {
            $driveFirmwareBin = @('.')
        }
        $result = (Test-UnwantedContent -Path $Path -RelativePath 'DriveFirmware' -Exclude $driveFirmwareBin -Type Warning -ResultsFile $ResultsFile -SkipTests $SkipTests) -and $result
    }

    return $result
}

function Test-BlockedFiles {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [System.String[]]
        $SkipTests,

        [Switch]
        $Test
    )

    $result = $true
    # Test that the contents do not have any blocked files
    $blockedFiles = @()
    [array]$allFiles = Get-ChildItem -Path $Path -Recurse -File
    Write-Verbose "Testing $($allFiles.Count) files for Zone.Identifier streams"
    foreach ($file in $allFiles) {
        $blockInfo = Get-Item -Path $file.FullName -Stream "Zone.Identifier" -ErrorAction SilentlyContinue
        if ($blockInfo) {
            $blockedFiles += $file.FullName 
        }
    }
    $testName = "BlockedFilesInContent"
    $testDescription = "  Testing for blocked files in content"
    Write-Host "$testDescription... " -ForegroundColor White -NoNewLine
    if ($blockedFiles.Count -eq 0) {
        Write-Pass
    } else {
        Write-Fail
        $result = $false
    }
    Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $true

    foreach ($blockedFile in $blockedFiles) {
        $testDescription = "  File $blockedFile is blocked"
        Write-Host "    $testDescription... " -ForegroundColor White -NoNewLine
        Write-Fail
        Add-XmlResultElement -ResultsFile $ResultsFile -Name "BlockedFile" -Description "Blocked file found: $blockedFile" -Result $false
    }

    return $result
}

function Test-Configuration {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [System.Version]
        $Version,

        [System.String[]]
        $SkipTests,

        [Switch]
        $Test
    )

    $result = $true
    # Test required files/folders are found
    $result =  (Test-SBEContent -Path $Path -ResultsFile $ResultsFile -SkipTest $SkipTests) -and $result
    if ($result) {
        # Test Policy.xml
        $result = (Test-WDACPolicy -Path $Path -ResultsFile $ResultsFile -SkipTests $SkipTests) -and $result

        # Test StorageDisks.xml
        if (Test-Path -Path (Join-Path -Path $Path -ChildPath 'Configuration\Disks\StorageDisks.xml')) {
            $testSDParams = @{
                Path = $Path
                RelativePath = 'Configuration\Disks'
                Filename = 'StorageDisks.xml'
                Test = $Test.IsPresent
            }
            $result = (Test-StorageDisks @testSDParams -ResultsFile $ResultsFile -SkipTests $SkipTests) -and $result
        } else {
            # StorageDisks.xml was not found, so DriveFirmware folder should be empty
            $driveFirmwarePath = (Join-Path -Path $Path -ChildPath 'DriveFirmware')
            if (Test-Path -Path $driveFirmwarePath) {
                $result = (Test-UnwantedContent -Path $Path -RelativePath 'DriveFirmware' -Exclude @('.') -Type Warning -ResultsFile $ResultsFile -SkipTests $SkipTests) -and $result
            }
        }
    }

    $checkDisks = $false
    $content = Get-SBESourceContent -Version $Version
    if (Test-Path -Path (Join-Path -Path $Path -ChildPath 'Configuration\Disks')) {
        $checkDisks = $true
    }
    # Check for extra files
    $cfgExclude = @(($content.Root | Where-Object Name -eq "Configuration").Content.Name)
    $result = (Test-UnwantedContent -Path $Path -RelativePath 'Configuration' -Exclude $cfgExclude -ResultsFile $ResultsFile -SkipTests $SkipTests) -and $result
    $ciExclude = @((($content.Root | Where-Object Name -eq "Configuration").Content | Where-Object Name -eq "CodeIntegrity").Content.Name)
    $result = (Test-UnwantedContent -Path $Path -RelativePath 'Configuration\CodeIntegrity' -Exclude $ciExclude -ResultsFile $ResultsFile -SkipTests $SkipTests) -and $result
    if ($true -eq $checkDisks) {
        $storExclude = @((($content.Root | Where-Object Name -eq "Configuration").Content | Where-Object Name -eq "Disks").Content.Name)
        $result = (Test-UnwantedContent -Path $Path -RelativePath 'Configuration\Disks' -Exclude $storExclude -ResultsFile $ResultsFile -SkipTests $SkipTests) -and $result
    }

    return $result
}

function Test-OrchestratedSBE {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [System.String[]]
        $SkipTests
    )

    $result = $true

    # BasicSBEUpdate is deprecated
    $contentMatchesSBEType = $true
    if ($global:AdvancedCapabilityTags -contains "BasicSBEUpdate") {
        $testName = "BasicSBEUpdateDeprecated"
        $testDescription = "Confirming Basic SBE isn't used"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        if ($true) {
            $testData = "Basic SBE is deprecated"
            Write-Fail -NoNewLine
            Write-Host ", $testData"
            $contentMatchesSBEType = $false
        } else {
            Write-Pass
        }
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $contentMatchesSBEType -Data $testData
    } else {
        $testName = "OrchestratedUpdateCAUContent"
        $testDescription = "Confirming Orchestrated Update SBE has CAU content"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        if (-not (Test-Path -Path (Join-Path -Path $Path -ChildPath 'CAUPlugins'))) {
            $testData = "CAUPlugins folder not found - Orchestrated SBE must have CAUPlugins content"
            Write-Fail -NoNewLine
            Write-Host ", $testData"
            $contentMatchesSBEType = $false
        } else {
            $childFiles = Get-ChildItem -Path (Join-Path -Path $Path -ChildPath 'CAUPlugins') -Recurse -File
            if ($childFiles.Count -eq 0) {
                $testData = "CAUPlugins folder is empty - Orchestrated SBE must have CAUPlugins content"
                Write-Fail -NoNewLine
                Write-Host ", $testData"
            } else {
                Write-Pass
            }
            $result = $result -and $contentMatchesSBEType
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $contentMatchesSBEType -Data $testData
        }
    }
    return $result
}

function Test-CAUContent {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [System.String[]]
        $SkipTests
    )

    $result = $true

    $cauParamOverridePath = Join-Path -Path $Path -ChildPath 'CAUPlugins/CAUParameterOverride.xml'
    # minimal sbe will not have CAUParameterOverride
    if (Test-Path -Path $cauParamOverridePath) {
        # Test schema.
        $testCAUParams = @{
            Path = $Path
            RelativePath = 'CAUPlugins'
            FileName = 'CAUParameterOverride.xml'
            SchemaPath = (Join-Path -Path $PSScriptRoot -ChildPath 'CAUParameterOverride.xsd')
        }
        $result = (Test-XML @testCAUParams -ResultsFile $ResultsFile -SkipTests $SkipTests) -and $result
    }
    # Test source CAUPlugins folder is valid
    $result = $result -and (Test-ValidCAUPluginsFolder -Path (Join-Path -Path $Path -ChildPath "CAUPlugins") -ResultsFile $ResultsFile)
    return $result
}

function Test-Drivers {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [Parameter(Mandatory = $true)]
        [System.Version]
        $Version,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [System.String[]]
        $SkipTests
    )

    $result = $true
    $dfresult = $true
    $driversFolders = @('DriversFE')

    foreach ($driversFolder in $driversFolders) {
        $driversPath = Join-Path -Path $Path -ChildPath $driversFolder
        if (Test-Path -Path $driversPath) {
            $testName = $driversFolder
            $testDescription = "Testing one or more *.inf file exists in $driversPath"
            Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
            $infFiles = Get-ChildItem -Path $driversPath -Filter *.inf -Recurse
            if ($infFiles.Count -ge 1) {
                Write-Pass
                Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $true

                Write-Host "  Testing *.inf files in $driversPath..." -ForegroundColor White
                foreach ($infFile in $infFiles) {
                    $testName = "Driver inf $($infFile.FullName.Replace($driversPath,''))"
                    $testDescription = "Testing inf $($infFile.FullName.Replace($driversPath,''))"
                    Write-Host "    $testDescription... " -ForegroundColor White -NoNewLine
                    $infFileIni = Get-IniFile -Path $infFile.FullName
                    $catalogFileKeys = $infFileIni.Version.Keys | Where-Object {$PSItem -like 'CatalogFile*'}
                    $catalogFile = foreach ($catalogFileKey in $catalogFileKeys) {
                        $infFileIni.Version."$catalogFileKey".Split(';;')[0].Trim()
                    }
                    if ($catalogFile -and $infFileIni.Version.DriverVer -and $infFileIni.Version.DriverVer.Contains(',') -and $infFileIni.Version.Class) {
                        $catalogFile = $catalogFile | Sort-Object -Unique
                        $driverVer = $infFileIni.Version.DriverVer.Split(';;')[0].Split(',')
                        Write-Pass -NoNewLine
                        Write-Host ", $($catalogFile -join ':'), $($driverVer[0].Trim()), $($driverVer[1].Trim()), $($infFileIni.Version.Class)" -ForegroundColor White
                        $script:drivers += [PSCustomObject]@{InfFile = $infFile.Name;Folder = $infFile.Directory.ToString().Replace($driversPath,'');CatalogFile = $($catalogFile -join ':');Date = $driverVer[0].Trim();Version = $driverVer[1].Trim();Class = $infFileIni.Version.Class}
                        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $true -Data "$($catalogFile -join ':'), $($driverVer[0].Trim()), $($driverVer[1].Trim()), $($infFileIni.Version.Class)"

                        # Parse inf and test signature of all files referenced as CatalogFile and CopyFiles
                        $testFiles = @($catalogFile)
                        foreach ($section in ($infFileIni.Keys | Where-Object {$PSItem -notin @('DestinationDirs')})) {
                            if ($infFileIni."$section".CopyFiles) {
                                foreach ($copyFiles in $infFileIni."$section".CopyFiles.Split(',').Trim()) {
                                    if ($infFileIni."$copyFiles") {
                                        foreach ($copyFile in $infFileIni."$copyFiles"."No-Name") {
                                            if (-not [System.String]::IsNullOrWhiteSpace($copyFile.Split(',')[1])) {
                                                $testFiles += $copyFile.Split(',')[1].Trim()
                                            } else {
                                                $testFiles += $copyFile.Split(',')[0].Trim()
                                            }
                                        }
                                    } else {
                                        $testFiles += $copyFiles.Trim().TrimStart('@')
                                    }
                                }
                            }
                        }
                        $testFiles = $testFiles | Sort-Object -Unique
                        foreach ($testFile in $testFiles) {
                            $shouldTestFile = $false
                            try {
                                $shouldTestFile = [Boolean]([System.IO.Path]::GetExtension($testFile) -in @('.cat','.sys','.dll'))
                            }
                            catch {
                                $testDescription = "Testing file '$testFile' path"
                                Write-Host "    $testDescription... " -ForegroundColor White -NoNewLine
                                Write-Fail -NoNewLine
                                Write-Host ", Format of filename is invalid (${PSItem.Exception.Message})" -ForegroundColor White
                                Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $false
                                $dfresult = $false
                                Continue
                            }
                            if ($shouldTestFile -eq $true) {
                                $testName = "Driver file exists '$testFile'"
                                $testDescription = "  Testing file referenced by .inf exists $testFile"
                                $testFileItems = @(Get-ChildItem -Recurse -File -Path $infFile.DirectoryName -Filter $testFile)
                                if ($testFileItems.Count -eq 0) {
                                    Write-Host "    $testDescription... " -ForegroundColor White -NoNewLine
                                    Write-Warn -NoNewLine
                                    Write-Host ", file not included in driver dir"
                                    Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Skip' -SkipResult $false
                                }
                                foreach ($testFileItem in $testFileItems) {
                                    Write-Host "    $testDescription... " -ForegroundColor White -NoNewLine
                                    Write-Pass
                                    Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $true
                                    $relativePath = $testFileItem.FullName.Replace($driversPath,'')
                                    $testName = "Driver file Microsoft signed $($relativePath)"
                                    $testDescription = "  Testing file $($relativePath) is signed by 'Microsoft Windows Hardware Compatibility Publisher'"
                                    Write-Host "    $testDescription... " -ForegroundColor White -NoNewLine
                                    try {
                                        $testPath = $testFileItem.FullName
                                        $testSigner = $null                               
                                        $signer = Get-AuthenticodeSignatureEx -FilePath $testPath
                                        if ($signer.SignerCertificate.Subject -like 'CN=Microsoft Windows Hardware Compatibility Publisher*') {
                                            $testSigner = $signer.SignerCertificate
                                        } elseif ($signer.NestedSigner.SignerCertificate.Subject -like 'CN=Microsoft Windows Hardware Compatibility Publisher*') {
                                            $testSigner = $signer.NestedSigner.SignerCertificate
                                        } elseif (-not [string]::IsNullOrWhiteSpace($signer.SignerCertificate.Subject)) {
                                            $thisSigner = $null
                                            $signerName = $signer.SignerCertificate.Subject.Split(",").Trim() | Where-Object { $PSItem -match 'CN=' }
                                            if ($null -ne $signerName) {
                                                $thisSigner = $signerName.Replace('CN=','')
                                            }
                                        } else {
                                            $thisSigner = $null
                                        }
                                        if ($testSigner) {
                                            Write-Pass -NoNewLine
                                            Write-Host ", $($testSigner.Thumbprint)" -ForegroundColor White
                                            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $true -Data $testSigner.Thumbprint
                                        } else {
                                            if ($driversFolder -in $SkipTests) {
                                                Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Skip' -SkipResult $false
                                                Write-Warn -NoNewLine
                                                Write-Host ", failed but skipped"
                                            } else {
                                                if ($null -eq $thisSigner) {
                                                    Write-Fail
                                                } else {
                                                    Write-Fail -NoNewLine
                                                    Write-Host ", file is signed by '$($thisSigner)'" -ForegroundColor White
                                                }
                                                Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $false
                                                $dfresult = $false
                                            }
                                        }
                                    }
                                    catch {
                                        Write-Fail -NoNewLine
                                        Write-Host ", $($PSItem.Exception.Message)" -ForegroundColor White
                                        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $false
                                        $dfresult = $false
                                    }
                                }
                            }
                        }
                    } else {
                        if ($driversFolder -in $SkipTests) {
                            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Skip' -SkipResult $false
                            Write-Warn -NoNewLine
                            Write-Host ", failed but skipped"
                        } else {
                            Write-Fail -NoNewLine
                            if ($null -eq $catalogFile) {
                                Write-Host ", no CatalogFile entries were found in the inf file" -ForegroundColor White
                            } elseif ($null -eq $infFileIni.Version.DriverVer) {
                                Write-Host ", DriverVer entry not found in the inf file" -ForegroundColor White
                            } elseif (-not $infFileIni.Version.DriverVer.Contains(',')) {
                                Write-Host ", DriverVer is not in the expected format of 'Date,Version'" -ForegroundColor White
                            } elseif ($null -eq $infFileIni.Version.Class) {
                                Write-Host ", Class entry not found in the inf file" -ForegroundColor White
                            } else {
                                Write-Host ", invalid driver inf file" -ForegroundColor White
                            }
                            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $false
                            $dfresult = $false
                        }
                    }
                }
            } else {
                if ($driversFolder -in $SkipTests) {
                    Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Skip' -SkipResult $false
                    Write-Warn -NoNewLine
                    Write-Host ", failed but skipped"
                } else {
                    Write-Fail
                    Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $false
                    $dfresult = $false
                }
            }
        }
        $result = $result -and $dfresult
    }

    return $result
}

function Test-WDACPolicy {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [System.String[]]
        $SkipTests
    )

    $testXMLParams = @{
        Path = $Path
        RelativePath = 'Configuration\CodeIntegrity'
        FileName = 'Policy.xml'
    }

    $schemaPath = (Join-Path -Path $PSScriptRoot -ChildPath 'cipolicy.xsd')
    if (Test-Path -Path $schemaPath) {
        $testXMLParams['SchemaPath'] = $schemaPath
    }

    $result = (Test-XML @testXMLParams -ResultsFile $ResultsFile -SkipTests $SkipTests) -and $result

    $policyPath = Join-Path -Path $Path -ChildPath (Join-Path -Path $testXMLParams.RelativePath -ChildPath $TestXMLParams.FileName)
    $supplementalPolicy = Import-Xml -Path $policyPath
    
    try {
        $testDescription = "Testing $policyPath Rules are proper"
        $testName = "$policyPath RulesCheck"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine

        $ns = New-Object Xml.XmlNamespaceManager $supplementalPolicy.NameTable
        $ns.AddNamespace("sipolicy", "urn:schemas-microsoft-com:sipolicy")
        $rules = [array]($supplementalPolicy.SelectNodes("//sipolicy:Rules", $ns).Rule)
        # Should only have only 1 rule
        if ($rules.Count -ne 1) {
            $testData = "Should have SiPolicy with 1 rule enabled"
            Write-Fail -NoNewLine
            Write-Host ", $testData"
            $result = $false
        } elseif (!($rules.Option -contains "Enabled:Unsigned System Integrity Policy")) {
            $testData = "Only 'Unsigned System Integrity Policy' rule should be enabled"
            Write-Fail -NoNewLine
            Write-Host ", $testData"
            $result = $false
        } else {
            Write-Pass
            $result = $result -and $true
        }
    } catch {
        $testData = "General error parsing Policy file"
        Write-Fail -NoNewLine
        Write-Host ", $testData"
        $result = $false
    }
    Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result -Data $testData
    return $result
}

function Test-License {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [System.String[]]
        $SkipTests
    )

    $result = $true

    $licensePath = Join-Path -Path $Path -ChildPath 'License'
    $result = (Test-Exists -Path $Path -RelativePath 'License' -ResultsFile $ResultsFile -SkipTests $SkipTests) -and $result
    if (Test-Path -Path $licensePath) {
        $result = (Test-XML -Path $licensePath -Filename 'OEM.xrm-ms' -ResultsFile $ResultsFile -SkipTests $SkipTests) -and $result
        $result = (Test-UnwantedContent -Path $Path -RelativePath 'License' -Exclude 'OEM.xrm-ms' -ResultsFile $ResultsFile -SkipTests $SkipTests) -and $result
    }

    return $result
}

function Test-Manifest {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [System.String]
        $RelativePath,

        [System.String]
        $FileName,

        [System.String]
        $Thumbprint,

        [Switch]
        $MicrosoftSigned,

        [System.String]
        $RootModule,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [System.String[]]
        $SkipTests
    )

    $result = $true

    $testPath,$testFileName = Get-TestVariables -Path $Path -RelativePath $RelativePath -FileName $FileName -FullPath:$FullPath
    $testDescription = "Testing $testFileName is a valid manifest"
    $testName = "$testFileName ManifestValid"

    Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine

    try {
        $testManifest = Test-ModuleManifest -Path $testPath -Verbose:$false -ErrorAction Stop
        Write-Pass
    } catch {
        Write-Fail
        $result = $false
    }

    if ($testName -in $SkipTests) {
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Skip' -SkipResult $result
        $result = $true
    } else {
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result
    }

    if ($result) {
        foreach ($manifestElement in @('RootModule')) {
            if ($PSBoundParameters.ContainsKey($manifestElement)) {
                $testName = "$testFileName $manifestElement"
                $testDescription = "Testing $testName is $(Get-Variable -Name $manifestElement -ValueOnly)"

                Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine

                if ($testManifest.$manifestElement -eq (Get-Variable -Name $manifestElement -ValueOnly)) {
                    Write-Pass
                } else {
                    Write-Fail
                    $result = $false
                }

                if ($testName -in $SkipTests) {
                    Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Skip' -SkipResult $result
                    $result = $true
                } else {
                    Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result
                }

                $PSBoundParameters.Remove($manifestElement)
            }
        }
        $result = (Test-Signed @PSBoundParameters) -and $result
    }

    return $result
}

function Test-Json {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [System.String]
        $RelativePath,

        [System.String]
        $FileName,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [System.String[]]
        $SkipTests
    )

    $result = $true

    $testPath,$testFileName = Get-TestVariables -Path $Path -RelativePath $RelativePath -FileName $FileName -FullPath:$FullPath
    $testDescription = "Testing $testFileName is valid JSON"
    $testName = "$testFileName Valid JSON"

    Write-Host "$Spacer  $testDescription... " -ForegroundColor White -NoNewLine

    try {
        Get-Content -Path $testPath | ConvertFrom-Json -ErrorAction Stop
        Write-Pass
    } catch {
        Write-Fail
        $result = $false
    }

    if ($testName -in $SkipTests) {
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Skip' -SkipResult $result
        $result = $true
    } else {
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result
    }
}

function Test-JsonSchema {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $JsonData,

        [Parameter(Mandatory = $true)]
        [System.String]
        $SchemaPath,
        
        [Parameter()]
        [System.String]
        $FriendlyName = "JsonData",
        
        [Parameter()]
        [System.String]
        $Pad = ""
    )
    $result = $false
    $testName = "Validate JSON contents of $FriendlyName"
    $testDescription = "$testName using $SchemaPath"
    Write-Host "$($Pad)$testDescription... " -ForegroundColor White -NoNewLine
    [string]$returnError = ""
    
    # Validate JSON schema
    try {
        $jsonSchema = Get-Content -Path $SchemaPath | ConvertFrom-Json
        $jsonProp = $JsonData | ConvertFrom-Json
        
        # Get all partner properties from JSON data
        $jsonDataProperties = $jsonProp | Get-Member -MemberType Properties | Select-Object -ExpandProperty Name

        # Validate each partner property has required fields defined in schema
        foreach ($property in $jsonDataProperties) {
            $fields = $jsonProp.$property.psobject.Properties | ForEach-Object { $_.Name }
            
            foreach ($requiredFields in $jsonSchema.anyOf) {
                $requiredFields = $requiredFields.required
                # Check required fields present in partner property fields
                $present = $requiredFields | ForEach-Object { $fields -contains $_ }
                if ($present -contains $false) {
                    $result = $false
                }
                else {
                    $result = $true
                    break
                }
            }
            if ($result -eq $false) {
                throw "JSON partner property: $property with fields: $fields does not match schema: $SchemaPath"
            }
        }

        # Validate partner property have fields that are defined in schema
        foreach ($property in $jsonDataProperties) {
            $fields = $jsonProp.$property.psobject.Properties | ForEach-Object { $_.Name }
            $schemaFields = $jsonSchema.properties
            # individually check $fields present in $schemaFields
            foreach ($field in $fields) {
                # fetch partner property field value
                $value = $jsonProp.$property.$field

                if ($null -eq $schemaFields.$field) {
                    throw "JSON partner property: $property with field: $field not present in schema: $SchemaPath"
                }

                # Validate field value is of same type as defined in schema
                if ($schemaType = $schemaFields.$field.type) {
                    # Convert JSON datatypes to equivalent .NET datatypes
                    switch ($schemaType) {
                        "array" { $schemaType = @($schemaType, "Object[]") }
                        "integer" { $schemaType = @($schemaType, "Int32") }
                    }
                    $valueType = $value.GetType().Name
                    if ($schemaType -notcontains $valueType) {
                        throw "JSON partner property: $property with field: $field has value: $value of type: $valueType not matching schema type: $schemaType"
                    }
                }
                # Validate field value is contained within an enum defined in schema
                elseif ($schemaEnum = $schemaFields.$field.enum) {
                    if ($schemaEnum -notcontains $value) {
                        throw "JSON partner property: $property with field: $field has value: $value not present in enum defined in schema: $SchemaPath"
                    }
                }
            }
        }
        Write-Pass
        $result = $true
    } catch {
        Write-Fail -NoNewline
        Write-Host ", $($PSItem.Exception.Message)" -ForegroundColor Gray
        $result = $false
        $returnError = $PSItem.Exception.Message
    } finally {
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result
    }

    return $result,$returnError
}

function Test-BinaryPath {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ExpectedRootPath,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [System.String[]]
        $SkipTests
    )

    $result = $true

    # Test that the binary path root is the expected folder.
    $testName = "'$($Path)' root path"
    $testDescription = "Testing $($testName) is '$($ExpectedRootPath)\'"

    Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
    $testResult = $Path.Split('\')[0] -eq $ExpectedRootPath
    if ($testResult) {
        Write-Pass
    } else {
        Write-Fail
        $result = $false
    }

    # NOTE: This test intentionally not skippable.
    Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $testResult

    return $result
}

function Test-SBEPackageContent {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $false)]
        [System.String]
        $Path,

        [Parameter(Mandatory = $true)]
        [ValidateSet('Build','Validate')]
        [System.String]
        $Mode,

        [Parameter(Mandatory = $true)]
        [ValidateSet('Validate','Build','Test')]
        [System.String]
        $Function,

        [System.String]
        $SBEManifestPath,

        [System.String]
        $SBEMetadataPath,

        [System.String]
        $Thumbprint,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [System.String[]]
        $SkipTests,

        [Switch]
        $Test
    )

    $result = $true

    Write-Host "Validating SBE package content in $Path..." -ForegroundColor White

    # Test SBE discovery manifest XML
    $testXMLParams = @{
        Path     = (Split-Path -Path $SBEManifestPath -Parent)
        FileName = (Split-Path -Path $SBEManifestPath -Leaf)
    }
    $result = (Test-XML @testXMLParams -ResultsFile $ResultsFile -SkipTests $SkipTests) -and $result

    # Get manifest
    <#  Not sure why this is here and it doesn't match a specific applicable update so it is likely not usuable/relevant
    $sbeManifest = Import-Xml -Path $SBEManifestPath
    foreach ($var in @('Publisher','Version')) {
        New-Variable -Name $var -Value (Get-XMLElement -Xml $sbeManifest -XmlName 'default' -ElementName $var)
    }
    #>

    # Test SBE manifest including schema
    $schemaFile = 'sbeDiscoveryManifest.xsd'
    $result = (Test-Metadata -Path $SBEManifestPath -SchemaFile $schemaFile -ResultsFile $ResultsFile -SkipTests $SkipTests) -and $result

    # Test SBE manfiest has version specific schema rules (e.g. 4.1 SBE entries must have LicenseUri, but 4.0 should not)
    $result = (Test-ManifestVersionSpecificRules -ManifestPath $SBEManifestPath -Version $version -Family $Family -ResultsFile $ResultsFile -SkipTests $SkipTests) -and $result

    # Test SBE metadata XML
    $testXMLParams = @{
        Path     = (Split-Path -Path $SBEMetadataPath -Parent)
        FileName = (Split-Path -Path $SBEMetadataPath -Leaf)
    }

    # Test SBE metadata including schema
    $schemaFile = 'sbeMetadata.xsd'
    $result = (Test-Metadata -Path $SBEMetadataPath -SchemaFile $schemaFile -ResultsFile $ResultsFile -SkipTests $SkipTests) -and $result

    # Test Version matches required format
    $result = (Test-MetadataVersionFormat -Version $version -ResultsFile $ResultsFile -SkipTests $SkipTests) -and $result

    # Test CustomActionPlan.xml
    if ($Function -eq 'Validate') {
        $result = (Test-CustomActionPlan -Path $Path -ResultsFile $ResultsFile -SkipTests $SkipTests) -and $result
    }

    # Test content for blocked files
    $result = (Test-BlockedFiles -Path $Path -ResultsFile $ResultsFile -SkipTests $SkipTests -Test:$Test) -and $result

    # Test Configuration folder and content
    $result = (Test-Configuration -Path $Path -ResultsFile $ResultsFile -Version $Version -SkipTests $SkipTests -Test:$Test) -and $result

    # Test Orchestrated SBE rules followed
    if ([System.Version]$Version -ge [System.Version]"4.2" ) {
        $result = (Test-OrchestratedSBE -Path $Path -ResultsFile $ResultsFile -SkipTests $SkipTests) -and $result
    }

    # Test CAU content folder and content
    $result = (Test-CAUContent -Path $Path -ResultsFile $ResultsFile -SkipTests $SkipTests) -and $result

    # Test Drivers folder and content
    $result = (Test-Drivers -Path $Path -Version $version -ResultsFile $ResultsFile -SkipTests $SkipTests) -and $result

    # Test root for unwanted content - warn only
    $content = Get-SBESourceContent -Version $Version
    $exclude = @($content.Root.Name)
    $null = Test-UnwantedContent -Path $Path -RelativePath '\' -Exclude $exclude -Type Warning -ResultsFile $ResultsFile -SkipTests $SkipTests

    return $result
}

function Get-SBEContentHash {
    [CmdletBinding()]
    [OutputType([System.String])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path
    )

    Write-Host "    Getting content hash of $Path... " -ForegroundColor White -NoNewLine

    # Get each individual file to hash.
    $contentFiles = (Get-ChildItem -Path $Path -File -Recurse).FullName

    # Sort files in case there are duplicates.
    $contentFiles = $contentFiles | Sort-Object -Unique

    $contentHash = "0"*64
    foreach ($contentFile in $contentFiles) {
        if (Test-Path -Path $contentFile) {
            $fileHashString = $null
            $fileHash = (Get-FileHash -Path $contentFile -Algorithm SHA256).Hash
            for($i=0; $i -lt $fileHash.Length; $i++) {
                $fileHashByte = [System.Convert]::ToByte($fileHash[$i], 16) -bxor [System.Convert]::ToByte($contentHash[$i], 16)
                $fileHashString += [System.Convert]::ToString($fileHashByte, 16).ToUpper([System.Globalization.CultureInfo]::InvariantCulture)
            }
            $contentHash = $fileHashString
        }
    }
    Write-Host "$contentHash" -ForegroundColor White

    return $contentHash
}

function Test-SBEParentPackage {
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ParentPath,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [System.String[]]
        $SkipTests
    )

    $result = $true

    # Remove or update select content, then compare.
    foreach ($packagePath in @($Path,$ParentPath)) {
        Write-Host "  Cleaning package in $packagePath... " -ForegroundColor White

        # Remove StorageDisks*.xml files and associated firmware binaries
        $storageDiskFiles = Get-ChildItem -Path (Join-Path -Path $packagePath -ChildPath 'Configuration\Disks') -Filter 'StorageDisks*.xml'
        foreach ($storageDiskFile in $storageDiskFiles) {
            Write-Host "    Importing $($storageDiskFile.Name)..."
            $storageDisksXml = [System.Xml.XmlDocument](Get-Content -Path $storageDiskFile.FullName)
            if ($targetFirmwareNodes = $storageDisksXml.SelectNodes("//Disk[TargetFirmware[Version!='' and BinaryPath!='']]")) {
                $binaryPaths = $targetFirmwareNodes.TargetFirmware.BinaryPath
                foreach ($binaryPath in $binaryPaths) {
                    $fullBinaryPath = Join-Path -Path $packagePath -ChildPath $binaryPath
                    if (Test-Path -Path $fullBinaryPath) {
                        Write-Host "    Removing $binaryPath..."
                        Remove-Item -Path $fullBinaryPath
                    }
                }
            }
            Write-Host "    Removing $($storageDiskFile.Name)..."  -ForegroundColor White
            Remove-Item -Path $storageDiskFile.FullName
        }

        # Remove license file
        Write-Host "    Removing license file..."  -ForegroundColor White
        Remove-Item -Path (Join-Path -Path $packagePath -ChildPath 'License\OEM.xrm-ms')

        # Modify firmware.json to remove specific fields
        $firmwareJsonFile = Join-Path -Path $packagePath -ChildPath 'Firmware\firmware.json'
        if (Test-Path -Path $firmwareJsonFile) {
            Write-Host "    Updating firmware.json..."  -ForegroundColor White
            $firmwareJson = Get-Content -Path $firmwareJsonFile -Raw | ConvertFrom-Json
            $updateIds = @('*Catalog')
            $removeFields = @('Version')
            foreach ($updateId in $updateIds) {
                foreach ($member in ($firmwareJson.FirmwareInventory.Members | Where-Object {$PSItem.Id -like $updateId})) {
                    foreach ($removeField in $removeFields) {
                        if ($null -ne $member.$removeField) {
                            $member.PSObject.Properties.Remove($removeField)
                        }
                    }
                }
            }
            $firmwareJson | ConvertTo-Json -Depth 10 | Out-File $firmwareJsonFile
        }

        # Get content hash of modified package
        if ($packagePath -eq $Path) {
            $packageHash = Get-SBEContentHash -Path $packagePath
        } else {
            $parentPackageHash = Get-SBEContentHash -Path $packagePath
        }
    }

    # Test that remaining package content is identical.
    $testName = "parent package content"
    $testDescription = "Testing $testName"

    Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
    if ($packageHash -eq $parentPackageHash) {
        Write-Pass
    } else {
        Write-Fail
        $result = $false
        # When content is not identical, report differences
        $parentFiles = Get-ChildItem -Path $ParentPath -Recurse -File
        $childFiles = Get-ChildItem -Path $Path -Recurse -File
        foreach ($file in $parentFiles) {
            $relativeFile = $file.FullName.Replace($ParentPath,'')
            if (Test-Path -Path (Join-Path -Path $Path -ChildPath $relativeFile)) {
                if (
                    (Get-FileHash -Path $file.FullName -Algorithm SHA256).Hash -ne
                    (Get-FileHash -Path (Join-Path -Path $Path -ChildPath $relativeFile) -Algorithm SHA256).Hash
                ) {
                    Write-Host "    Files are different: $relativeFile"
                }
            } else {
                Write-Host "    File does not exist in new package: $relativeFile"
            }
        }
        foreach ($file in $childFiles) {
            $relativeFile = $file.FullName.Replace($Path,'')
            if (-not (Test-Path -Path (Join-Path -Path $ParentPath -ChildPath $relativeFile))) {
                Write-Host "    File does not exist in parent package: $relativeFile"
            }
        }
    }

    # NOTE: This test intentionally not skippable.
    Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result $result

    return $result
}

function New-CustomActionPlan {
    [CmdletBinding()]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path
    )

    # Create the action plan XML.
    $actionPlan = New-Xml -Root 'Action'
    $xmlRoot = $actionPlan.SelectSingleNode("/Action")
    $xmlRoot.SetAttribute('Name','SolutionBuilderExtensionUpdate')
    $xmlRoot.SetAttribute('Description','Update Azure Stack HCI with Solution Builder Extension package.')
    $null = $actionPlan.AppendChild($xmlRoot)
    $xmlSteps = $actionPlan.CreateElement('Steps')
    $null = $xmlRoot.AppendChild($xmlSteps)
    # before update step
    $xmlStep = $actionPlan.CreateElement('Step')
    $xmlStep.SetAttribute('Index','90')
    $xmlStep.SetAttribute('Name','[SBE] Initialize SBE Update')
    $xmlStep.SetAttribute('Description','Initialize SBE-only update steps.')
    $null = $xmlSteps.AppendChild($xmlStep)
    $xmlTask = $actionPlan.CreateElement('Task')
    $xmlTask.SetAttribute('RolePath','SBE')
    $xmlTask.SetAttribute('ActionType','[SBE] Initialize Solution Update')
    $null = $xmlStep.AppendChild($xmlTask)
    # update step
    $xmlStep = $actionPlan.CreateElement('Step')
    $xmlStep.SetAttribute('Index','100')
    $xmlStep.SetAttribute('Name','SBE Package Update')
    $xmlStep.SetAttribute('Description','Perform Solution Builder Extension update.')
    $null = $xmlSteps.AppendChild($xmlStep)
    $xmlTask = $actionPlan.CreateElement('Task')
    $xmlTask.SetAttribute('RolePath','SBE')
    $xmlTask.SetAttribute('ActionType',$ACTIONPLANNAME)
    $null = $xmlStep.AppendChild($xmlTask)
    # after update step
    $xmlStep = $actionPlan.CreateElement('Step')
    $xmlStep.SetAttribute('Index','110')
    $xmlStep.SetAttribute('Name','[SBE] Complete SBE Update')
    $xmlStep.SetAttribute('Description','Complete SBE-only update steps')
    $null = $xmlSteps.AppendChild($xmlStep)
    $xmlTask = $actionPlan.CreateElement('Task')
    $xmlTask.SetAttribute('RolePath','SBE')
    $xmlTask.SetAttribute('ActionType','[SBE] Complete Solution Update')
    $null = $xmlStep.AppendChild($xmlTask)

    # Save the action plan XML file.
    Write-XmlFile -Xml $actionPlan -Path (Join-Path -Path $Path -ChildPath 'CustomActionPlan.xml')
}

function New-SBEManifest {
    [CmdletBinding()]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [System.String]
        $UpdateName,

        [System.String]
        $Publisher,

        [System.Uri]
        $LicenseUri,

        [System.String]
        $Copyright,

        [System.String]
        $PartnerProperties,

        [System.String]
        $CredentialListSchema,

        [System.String]
        $Family,

        [System.Xml.XmlDocument]
        $SupportedModelsXML,

        [System.String]
        $PriorReleaseManifest,

        [System.Xml.XmlDocument]
        $SupportedScenariosXML,

        [System.String]
        $ReleaseType,

        [System.String]
        $Version,

        [System.String]
        $Description,

        [System.Uri]
        $KBLink,

        [System.String]
        $NotifyMsg,

        [System.String]
        [ValidateSet('Notify','Distribute','DownloadConnector')]
        $FileType="Notify",

        [Parameter(ParameterSetName = 'Build')]
        [System.Uri]
        $ZipUri="",

        [Parameter(ParameterSetName = 'Build')]
        [System.Uri]
        $MetadataUri="",

        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile
    )

    # map between our build release types and what the manifest schema actually uses
    $releaseTypeMap = @{
        "Draft"="Draft"
        "Release"="OEMRelease"
        "FirstRelease"="OEMRelease"
    }

    $actualReleaseType = $ReleaseType
    if ($null -ne $releaseTypeMap[$ReleaseType]) {
        $actualReleaseType = $releaseTypeMap[$ReleaseType]
        Write-Host "Mapping '$ReleaseType' ReleaseType to manifest schema value of '$($releaseTypeMap[$ReleaseType])'"
    }

    $result = $true

    Write-Host "Generating ReleaseType '$actualReleaseType' manifest..." -ForegroundColor White
    $testDescription = "Testing manifest created "
    $testName = "SBE Discover manifest creation didn't fail"
    Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine

    try {
        $rootName = "SBEUpdatesManifest"
        $sbeManifest = New-Xml -Root $rootName
        $xmlRoot = $sbeManifest.SelectSingleNode("/$rootName")
        $manifestInfo = $sbeManifest.CreateElement('ManifestInfo')
        $manifestInfo.SetAttribute('ManifestType', 'SBE')
        $manifestInfo.SetAttribute('ReleaseType', $actualReleaseType)
        $manifestInfo.SetAttribute('CreationDate', (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ"))
        $null = $xmlRoot.AppendChild($manifestInfo)
        $applicableUpdate =$sbeManifest.CreateElement('ApplicableUpdate')
        $applicableUpdate.SetAttribute('Version', $Version)
        $applicableUpdate.SetAttribute('Type', 'SBE')
        $applicableUpdate.SetAttribute('Family', $Family)
        $null = $xmlRoot.AppendChild($applicableUpdate)
        $null = $applicableUpdate.AppendChild($sbeManifest.ImportNode($SupportedScenariosXML.SelectSingleNode("/ValidatedConfigurations"),$true))
        if ([System.Version]$Version -gt [System.Version]"4.1.0.0") {
            $props = $sbeManifest.CreateElement('PartnerProperties')
            $cdata = $sbeManifest.CreateCDataSection("`n$PartnerProperties`n")
            $null = $props.AppendChild($cdata)
            $null = $applicableUpdate.AppendChild($props)
            $creds = $sbeManifest.CreateElement('CredentialList')
            $cdata = $sbeManifest.CreateCDataSection("`n$CredentialListSchema`n")
            $null = $creds.AppendChild($cdata)
            $null = $applicableUpdate.AppendChild($creds)
        }
        $updateInfo = $sbeManifest.CreateElement('UpdateInfo')
        $null = $applicableUpdate.AppendChild($updateInfo)
        $metadata = $sbeManifest.CreateElement('MetadataFile')
        $metadata.SetAttribute('Name', "SBE_${Publisher}_${Family}_${Version}.xml")
        $metadata.SetAttribute('Uri', $MetadataUri)
        $null = $applicableUpdate.AppendChild($metadata)
        $file = $sbeManifest.CreateElement('File')
        $file.SetAttribute('Name', "SBE_${Publisher}_${Family}_${Version}.zip")
        $file.SetAttribute('Uri', $zipUri)
        $file.SetAttribute('NotifyUri', $KBLink)
        $file.SetAttribute('Type', $FileType)
        if ("Notify" -eq $FileType) {
            if ([System.String]::IsNullOrWhiteSpace($NotifyMsg)) {
                "Additional content required to install Solution Extension update.  Please download the SBE and add using Windows Admin Center update tool or Add-SolutionUpdate."
            }
        }
        elseif ("Distribute" -eq $FileType) {
            if ([System.String]::IsNullOrWhiteSpace($zipUri)) {
                throw "Can't build 'Distribute' type SBE if a -ZipUri isn't provided."
            }
        }
        $file.SetAttribute('NotifyMsg', $NotifyMsg)
        $null = $applicableUpdate.AppendChild($file)
        $elementList = @(
            'UpdateName'
            'Publisher'
            'LicenseUri'
            'Copyright'
            'Version'
            'SupportedModels'
            'PackageSizeInMb'
            'Description'
            'PackageHash'
            'UpdateImpact'
            'AdvancedSBECapabilities'
        )
        if ([System.Version]$Version -lt [System.Version]"4.2.0.0") {
            $elementList = @(
                'UpdateName'
                'Publisher'
                'LicenseUri'
                'Copyright'
                'Version'
                'SupportedModels'
                'PackageSizeInMb'
                'Description'
                'PackageHash'
                'UpdateImpact'
            )
        }
        if ([System.Version]$Version -lt [System.Version]"4.1.0.0") {
            $elementList = @(
                'UpdateName'
                'Publisher'
                'Version'
                'SupportedModels'
                'PackageSizeInMb'
                'Description'
                'PackageHash'
                'UpdateImpact'
            )
        }
        foreach ($element in $elementList) {
            if ($element -eq 'SupportedModels') {
                $null = $updateInfo.AppendChild($sbeManifest.ImportNode($SupportedModelsXML.SelectSingleNode("/SupportedModels"),$true))
            }
            elseif ($element -eq 'AdvancedSBECapabilities') {
                $advancedSBECapabilities = $sbeManifest.CreateElement('AdvancedSBECapabilities')
                foreach ($capability in $global:AdvancedCapabilityTags) {
                    $xmlElement = $sbeManifest.CreateElement("Capability")
                    $xmlElement.InnerText = $capability
                    $null = $advancedSBECapabilities.AppendChild($xmlElement)
                }
                $null = $updateInfo.AppendChild($advancedSBECapabilities)
            }
            else {
                $xmlElement = $sbeManifest.CreateElement($element)
                switch ($element) {
                    'PackageSizeInMb' {
                        $xmlElement.InnerText = '0'
                    }
                    'UpdateImpact' {
                        $xmlElement.InnerText = ''
                    }
                    'LicenseUri' {
                        $xmlElement.InnerText = (Get-Variable -Name "LicenseUri" -Value).ToString()
                    }
                    default {
                        if ($PSBoundParameters.ContainsKey($element)) {
                            $xmlElement.InnerText = Get-Variable -Name $element -Value
                        }
                    }
                }
                $null = $updateInfo.AppendChild($xmlElement)
            }
        }

        Write-Pass
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Pass'
    }
    catch {
        Write-Fail
        $errorDetails = $PSItem | Format-List * | Out-String
        Write-Host "Failed generate manifest:`n$errorDetails"
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Fail'
        $result = $false
    }

    if ([System.String]::IsNullOrEmpty($PriorReleaseManifest)) {
        Write-Host "No prior release manifest ... skipping append" -ForegroundColor White
    }
    else {
        if (Test-Path -Path $PriorReleaseManifest) {
            try {
                $priorXML = Import-Xml -Path $PriorReleaseManifest
            }
            catch {
                throw "Import of '$($PriorReleaseManifest)' failed with the following error:`n$($PSitem.Exception.Message)"
            }
            try {
                $priorReleaseList = $priorXML.SelectNodes("//ApplicableUpdate")
                foreach ($priorRelease in $priorReleaseList) {
                    $testDescription = "Adding prior release entries Family=$($priorRelease.Family) Version=$($priorRelease.Version) "
                    $testName = "Add prior release entries Family=$($priorRelease.Family) Version=$($priorRelease.Version)"
                    Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine

                    if ($priorRelease.Version -eq $Version -and $priorRelease.Family -eq $Family) {
                        Write-Fail
                        Write-Host "SBEBuild.ps1 does not currently support replacing past releases - please manually edit the past release XML manually to modify fields that support modification (see SBE specification) and revalidate your SBE."
                        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Fail'
                        $result = $false
                    }
                    else {
                        $null = $xmlRoot.AppendChild($sbeManifest.ImportNode($priorRelease,$true))
                        if ($priorRelease.UpdateInfo.Publisher -ne $Publisher) {
                            $hitWarning = $true
                            Write-Warn -NoNewLine
                            Write-Host ", The publisher name has been changed from $($priorRelease.UpdateInfo.Publisher) in the prior release to $Publisher in the current build. $PriorReleaseManifest may not be correct prior release manifest for this build." -ForegroundColor Yellow
                        }
                        else {
                            Write-Pass
                            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Pass'
                        }
                    }
                }
            }
            catch {
                Write-Fail
                $errorDetails = $PSItem | Format-List * | Out-String
                Write-Host "Failed trying to append prior releases to manifest:`n$errorDetails"
                Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Fail'
                $result = $false
            }
        }
    }
    Write-XmlFile -Xml $sbeManifest -Path $Path
    return $result
}

function New-SBEMetadata {
    [CmdletBinding()]
    Param (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [Parameter(Mandatory = $true)]
        [System.String]
        $Publisher,

        [Parameter(Mandatory = $true)]
        [System.String]
        $Family,

        [Parameter(Mandatory = $true)]
        [System.String]
        $Version,

        [Parameter(Mandatory = $false)]
        [System.String]
        $ZipHash,

        [Parameter(Mandatory = $true)]
        [PSCustomObject]
        $TrackedItems,
        
        [Parameter(Mandatory = $true)]
        [HashTable[]]
        $SWBOMContents
    )

    $rootName = "SBEDetailedMetadata"
    $sbeMetadata = New-Xml -Root $rootName
    $xmlRoot = $sbeMetadata.SelectSingleNode("/$rootName")

    $manifestInfo = $sbeMetadata.CreateElement('ManifestInfo')
    $manifestInfo.SetAttribute('ManifestType', "SBE Metadata")
    $manifestInfo.SetAttribute('CreationDate', (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ"))
    if ($null -ne $scriptVersion) {
        $manifestInfo.SetAttribute('SBEBuildVersion', $scriptVersion)
    }
    $null = $xmlRoot.AppendChild($manifestInfo)
    
    # Add TrackedContents entries to metadata XML
    $trackedContents = $sbeMetadata.CreateElement('TrackedContents')
    Write-Host "    Creating $($TrackedItems.Count) TrackedContents metadata xml entries..."
    $failed = 0
    if ($null -eq $TrackedItems -or $TrackedItems.Count -eq 0) {
        Write-Host "      Warning : No TrackedContents" -ForegroundColor Yellow
    } else {
        $attributes = @(
            'Id'
            'Name'
            'Version'
            'Phase'
            'UpdateSecs'
            'RebootRequired'
        )
        foreach ($item in $TrackedItems) {
            $validElement = $true
            $xmlElement = $sbeMetadata.CreateElement('Item')
            foreach ($attribute in $attributes) {
                $validAttr = $true
                switch ($attribute) {
                    {$PSItem -in @('Id', 'Name', 'Version')} {
                        if ([string]::IsNullOrWhiteSpace($item.$attribute)) {
                            Write-Host "    Failed : " -ForegroundColor Red -NoNewLine
                            Write-Host "$($attribute) must not be null or whitespace: '$($item.$attribute)'"
                            $validAttr = $false
                        }
                    }
                    'UpdateSecs' {
                        $isInteger = try { ([convert]::ToInt32($item.$attribute) -eq $item.$attribute) } catch { $false }
                        if (($false -eq $isInteger) -or ($item.$attribute -lt 0)) {
                            Write-Host "    Failed : " -ForegroundColor Red -NoNewLine
                            Write-Host "$($attribute) must be a positive integer value: '$($item.$attribute)'"
                            $validAttr = $false
                        }
                    }
                    'RebootRequired' {
                        if (-not ($item.$attribute -cmatch "^(Yes|No|Unknown)$")) {
                            Write-Host "    Failed : " -ForegroundColor Red -NoNewLine
                            Write-Host "$($attribute) must be 'Yes', 'No' or 'Unknown': '$($item.$attribute)'"
                            $validAttr = $false
                        }
                    }
                    default {
                    }
                }
                if ($true -eq $validAttr) {
                    $xmlElement.SetAttribute($attribute, $item.$attribute)
                } else {
                    $validElement = $false
                }
            }
            if ($true -eq $validElement) {
                $null = $trackedContents.AppendChild($xmlElement)
            } else {
                $failed++
            }
        }
    }
    if ($failed -eq 0) {
        $null = $xmlRoot.AppendChild($trackedContents)
    } else {
        throw "Invalid attributes found in TrackedItems [$failed]"
    }
    
    # Add SWBOM entries to metadata xml
    $swBOM = $sbeMetadata.CreateElement('SbeSWBom')
    Write-Host "    Creating $($SWBOMContents.Count) SbeSWBOM metadata xml entries..."
    foreach ($item in $SWBOMContents) {
        $xmlElement = $sbeMetadata.CreateElement('File')
        $attributes = @(
            'Name'
            'RelativePath'
            'Hash'
        )
        foreach ($attribute in $attributes) {
            $xmlElement.SetAttribute($attribute, $item.$attribute)
            $null = $swBOM.AppendChild($xmlElement)
        }
    }
    $null = $xmlRoot.AppendChild($swBOM)
    
    Write-XmlFile -Xml $sbeMetadata -Path $Path
}


function New-SBETempManifestFile {
    Write-Host "Creating temporary SBE Manifest file..." -ForegroundColor Gray
    $thisManifestPath = (New-TemporaryFile).FullName
    $manifestParams = @{
        Path = $thisManifestPath
        UpdateName = $UpdateName
        Publisher = $Publisher
        LicenseUri = $LicenseUri
        Copyright = $Copyright
        PartnerProperties = $PartnerProperties
        CredentialListSchema = $CredentialListSchema
        SupportedModelsXML = $SupportedModelsXML
        Version = $Version.ToString()
        Description =  $Description
        KBLink = $KBLink
        Family = $Family
        NotifyMsg = $NotifyMsg
        ReleaseType = $ReleaseType
        SupportedScenariosXML = $SupportedScenariosXML
        PriorReleaseManifest = $PriorReleaseManifest
        ResultsFile = $resultsFile
    }
    $solExtRelPath = "Configuration\SolutionExtension"
    $solExtRoot = Join-Path -Path $packagePath -ChildPath $solExtRelPath
    $solExtFileName = "SolutionExtension.psd1"
    if ((Test-Path -Path $solExtRoot) -and (Test-Path -Path (Join-Path -Path $solExtRoot -ChildPath $solExtFileName))) {
        $moduleData = Import-PowerShellDataFile -Path (Join-Path -Path $solExtRoot -ChildPath $solExtFileName)
        if ($null -ne $moduleData.PrivateData.PSData.Tags) {
            if ($moduleData.PrivateData.PSData.Tags -contains "DownloadConnector") {
                if ([System.Version]$Version -lt "4.1.0.0") {
                    Throw "DownloadConnector capability is not supported prior to SBE 4.1. Use an SBE 4.1.x.x value for -Version."
                }
                Write-Host "This SBE declares it supports DownloadConnector - Setting FileType = 'DownloadConnector'."
                $manifestParams['FileType'] = 'DownloadConnector'
            }
        }
    }
    $script:validate = New-SBEManifest @manifestParams
    return $thisManifestPath
}

function New-SBETempMetadataFile {
    Write-Host "  Creating temporary SBE Metadata file..." -ForegroundColor Gray

    $trackedItems = @()
    try {
        $solExtRelPath = "Configuration\SolutionExtension"
        $solExtRoot = Join-Path -Path $packagePath -ChildPath $solExtRelPath
        $solExtFileName = "SolutionExtension.psd1"
        if ((Test-Path -Path $solExtRoot) -and (Test-Path -Path (Join-Path -Path $solExtRoot -ChildPath $solExtFileName))) {
            $moduleData = Import-PowerShellDataFile -Path (Join-Path -Path $solExtRoot -ChildPath $solExtFileName)
            if ($null -ne $moduleData.PrivateData.PSData.Tags) {
                if ($moduleData.PrivateData.PSData.Tags -contains "FullScanning") {
                    Import-Module (Join-Path -Path $solExtRoot -ChildPath $solExtFileName) -Force
                    $trackedItems = Get-SBEContentsInventory
                    # check for empty or null trackedItems
                    if ($null -eq $trackedItems) {
                        Write-Host " Warning : No TrackedItems returned by Get-SBEContentsInventory" -ForegroundColor Yellow
                        $trackedItems = @()
                    }
                }
            }
        }
    }
    catch {
        Write-Host "[ERROR] Failed to TrackedContents via Get-SBEContentsInventory $($PSItem.Exception.Message)" -ForegroundColor Red
        Throw "Failed to get TrackedContents via SolutionExtension module."
    }
    
    $thisMetadataPath = (New-TemporaryFile).FullName
    $metadataParams = @{
        Path = $thisMetadataPath
        Publisher = $Publisher
        Version = $Version.ToString()
        Family =  $Family
        TrackedItems = $trackedItems
        SWBOMContents = (Get-SWBOMContent -Path $packagePath)
    }
    New-SBEMetadata @metadataParams
    return $thisMetadataPath
}

function Get-StandardizedWDACPolicy {
    [CmdletBinding()]
    Param (
        [System.String]
        [Parameter(Mandatory = $true)]
        $PolicyFile,

        [System.String]
        $BasePolicyGuid = "{A6368F66-E2C9-4AA2-AB79-8743F6597683}",
        
        [System.String]
        $PolicyGuid = "{8B392BEE-EC77-4D29-9E8D-9F3B0CEE0E59}",
        
        [System.String]
        $PolicyVersion = '1.0.0.0',

        [System.String]
        [Parameter(Mandatory = $true)]
        $SBEVersion,

        [System.Security.Cryptography.X509Certificates.X509Certificate2]
        $TestSignCert,

        [Parameter(Mandatory = $true)]
        [System.String]
        $Publisher,

        [Parameter(Mandatory = $true)]
        [System.String]
        $Family
    )

    try {
        Write-Host "Creating standardized supplemental WDAC policy file..." -ForegroundColor White
        $updatedPolicyFile = (New-TemporaryFile).FullName
        Write-Host "  Copying original Policy.xml file to '$($updatedPolicyFile)'... " -NoNewLine
        if (-not(Test-Path -Path $PolicyFile)) {
            Write-Fail
            throw "PolicyFile could not be found: '$($PolicyFile)'."
        }
        Copy-Item -Path $PolicyFile -Destination $updatedPolicyFile -Force
        if (Test-Path -Path $updatedPolicyFile) {
            Write-Pass
        } else {
            Write-Fail
            throw "Unable to copy PolicyFile to '$($updatedPolicyFile)'."
        }

        Write-Host "  Standardizing CI supplemental policy rules ..."
        # Refine the WDAC policy rules
        foreach ($ruleIndex in (0..20)) {
            if (@(6) -contains $ruleIndex) {
                # Keep only rule for unsigned polices
                Set-RuleOption -FilePath $updatedPolicyFile -Option $ruleIndex
            } else {
                # Delete the rest
                if ($ruleIndex -ge 17) {
                    # will produce warnings for rules 17-20 if run on a pre-1903 system
                    Set-RuleOption -FilePath $updatedPolicyFile -Option $ruleIndex -Delete -WarningAction SilentlyContinue
                }
                else {
                    Set-RuleOption -FilePath $updatedPolicyFile -Option $ruleIndex -Delete
                }
            }
        }

        Write-Host "  Forcing HVCIOptions to 'None'..."
        Set-HVCIOptions -FilePath $updatedPolicyFile -None

        if ($null -ne $TestSignCert) {
            Write-Host "  Adding TestSigning certificate to Signers Rule..."
            $tempCertFolder = New-TempFolder
            $tempCertFile = (Join-Path -Path $tempCertFolder -ChildPath "TestSigning.cer")
            $null = Export-Certificate -Cert $TestSignCert -FilePath $tempCertFile
            Add-SignerRule -FilePath $updatedPolicyFile -CertificatePath $tempCertFile -User
            $null = Remove-Item -Path $tempCertFolder -Recurse -Force
        }

        Write-Host "  Setting CI supplemental policy version to $PolicyVersion ..."
        Set-CIPolicyVersion -FilePath $updatedPolicyFile -Version $PolicyVersion
        Write-Host "  Setting CI supplemental PolicyName and PolicyId to match SBE publisher, family and version ..."
        Set-CIPolicyIdInfo -FilePath $updatedPolicyFile -PolicyName "SBE $($Publisher) $($Family) $($SBEVersion) supplemental policy" -PolicyId "SBE-$($SBEVersion)"

        Write-Host "  Standardizing Namespace and PolicyType..."
        $policy = New-Object -TypeName System.Xml.XmlDocument
        $policy.PreserveWhitespace = $true
        $xmlTextReader = New-Object -TypeName System.Xml.XmlTextReader -ArgumentList $updatedPolicyFile
        $policy.Load($xmlTextReader)
        $xmlTextReader.Dispose()
        $ns = New-Object Xml.XmlNamespaceManager $policy.NameTable
        $ns.AddNamespace("sipolicy", "urn:schemas-microsoft-com:sipolicy")
        $rootElement = $policy.DocumentElement
        $rootElement.SetAttribute("PolicyType", "Supplemental Policy")

        $policyTypeID = $rootElement.SelectSingleNode("//sipolicy:PolicyTypeID", $ns)
        if ($null -ne $policyTypeID) {
            Write-Host "    Removing old <PolicyTypeID> element... "
            $null = $rootElement.RemoveChild($policyTypeID)
        }

        Write-Host "  Standardizing base policy ID to '$($BasePolicyGuid)'..."
        $basePolicyIDElement = $rootElement.BasePolicyID
        if ($null -eq $basePolicyIDElement) {
            $basePolicyID = $policy.CreateElement("BasePolicyID", "urn:schemas-microsoft-com:sipolicy")
            $basePolicyID.InnerText = $BasePolicyGuid
            $node = $rootElement.AppendChild($basePolicyID)
            $newline = $policy.CreateWhitespace("`r`n")
            $indent = $policy.CreateWhitespace("  ")
            $null = $rootElement.InsertBefore($indent, $node)
            $null = $rootElement.InsertAfter($newline, $node)
        } else {
            $rootElement.BasePolicyID = $BasePolicyGuid
        }

        Write-Host "  Standardizing supplemental policy ID to '$($PolicyGuid)'..."
        $policyIdElement = $rootElement.PolicyID
        if ($null -eq $policyIdElement) {
            $policyID = $policy.CreateElement("PolicyID", "urn:schemas-microsoft-com:sipolicy")
            $policyID.InnerText = $PolicyGuid
            $node = $rootElement.AppendChild($policyID)
            $newline = $policy.CreateWhitespace("`r`n")
            $indent = $policy.CreateWhitespace("  ")
            $null = $rootElement.InsertBefore($indent, $node)
            $null = $rootElement.InsertAfter($newline, $node)
        } else {
            $rootElement.PolicyID = $PolicyGuid
        }

        Write-Host "  Writing updated XML to file '$($updatedPolicyFile)'..."
        $utf8Encoding = New-Object System.Text.UTF8Encoding($false)
        $streamWriter = New-Object System.IO.StreamWriter($updatedPolicyFile, $false, $utf8Encoding)
        $policy.Save($streamWriter)
        $streamWriter.Close()

        return $updatedPolicyFile
    }
    catch {
        Write-Host "[ERROR] $($PSItem.Exception.Message)" -ForegroundColor Red
        return $null
    }
}

function Test-StandardizedWDACPolicy {
    [CmdletBinding()]
    Param (
        [System.String]
        [Parameter(Mandatory = $true)]
        $PolicyFile,

        [System.String]
        $BasePolicyGuid = "{A6368F66-E2C9-4AA2-AB79-8743F6597683}",
        
        [System.String]
        $PolicyGuid = "{8B392BEE-EC77-4D29-9E8D-9F3B0CEE0E59}",
        
        [System.String]
        $PolicyVersion = '1.0.0.0',

        [System.String]
        [Parameter(Mandatory = $true)]
        $SBEVersion,

        [System.Security.Cryptography.X509Certificates.X509Certificate2]
        $TestSignCert,
        
        [Parameter(Mandatory = $true)]
        [System.String]
        $ResultsFile,

        [Parameter(Mandatory = $true)]
        [System.String]
        $Publisher,

        [Parameter(Mandatory = $true)]
        [System.String]
        $Family
    )

    try {
        $result = $true
        Write-Host "Validating standardized supplemental WDAC policy file..." -ForegroundColor White
        $testDescription = "Testing Policy.xml file exists"
        $testName = "Standardized WDAC Policy Exists"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        if (Test-Path -Path $PolicyFile) {
            Write-Pass
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Pass'
        } else {
            Write-Fail
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Fail'
            return $false
        }

        [System.Xml.XmlDocument]$policyXml = Get-Content -Path $PolicyFile -Raw
        $policyIdInfo = Get-CIPolicyIdInfo -FilePath $PolicyFile
        $testDescription = "Testing PolicyInfo Name is standardized"
        $testName = "Standardized WDAC PolicyInfo Name"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        $polName = ($policyIdInfo | Where-Object ValueName -eq 'Name').Value
        if ($polName -eq "SBE $Publisher $Family $SBEVersion supplemental policy" -or ($SBEVersion.StartsWith("4.0") -and $polName -eq "SBE $Publisher $Family supplemental policy")) {
            Write-Pass
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Pass'
        } else {
            Write-Fail -NoNewLine
            Write-Host ", $($polName)" -ForegroundColor White
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Fail' -Data $polName
            $result = $false
        }
        
        $testDescription = "Testing PolicyInfo ID is standardized"
        $testName = "Standardized WDAC PolicyInfo ID"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        $polInfoId = ($policyIdInfo | Where-Object ValueName -eq 'Id').Value
        if ($polInfoId -eq "SBE-$($SBEVersion)") {
            Write-Pass
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Pass'
        } else {
            Write-Fail -NoNewLine
            Write-Host ", $($polInfoId)" -ForegroundColor White
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Fail' -Data $polInfoId
            $result = $false
        }
        
        $testDescription = "Testing VersionEx is '$($PolicyVersion)'"
        $testName = "Standardized WDAC VersionEx"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        [string]$polVer = $policyXml.SiPolicy.VersionEx
        if ($polVer -eq $PolicyVersion) {
            Write-Pass
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Pass'
        } else {
            Write-Fail -NoNewLine
            Write-Host ", $($polVer)" -ForegroundColor White
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Fail' -Data $polVer
            $result = $false
        }
        
        $testDescription = "Testing BasePolicyId GUID is standardized"
        $testName = "Standardized WDAC BasePolicyID"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        [string]$polBaseId = $policyXml.SiPolicy.BasePolicyID
        if ($polBaseId -eq $BasePolicyGuid) {
            Write-Pass
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Pass'
        } else {
            Write-Fail -NoNewLine
            Write-Host ", $($polBaseId)" -ForegroundColor White
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Fail' -Data $polBaseId
            $result = $false
        }
        
        $testDescription = "Testing PolicyId GUID is standardized"
        $testName = "Standardized WDAC PolicyID"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        [string]$polId = $policyXml.SiPolicy.PolicyID
        if ($polId -eq $PolicyGuid) {
            Write-Pass
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Pass'
        } else {
            Write-Fail -NoNewLine
            Write-Host ", $($polId)" -ForegroundColor White
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Fail' -Data $polId
            $result = $false
        }
        
        $testDescription = "Testing HvciOptions value is '0'"
        $testName = "Standardized WDAC HvciOptions"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        [string]$polHvciOpt = $policyXml.SiPolicy.HvciOptions
        if ($polHvciOpt -eq '0') {
            Write-Pass
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Pass'
        } else {
            Write-Fail -NoNewLine
            Write-Host ", $($polHvciOpt)" -ForegroundColor White
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Fail' -Data $polHvciOpt
            $result = $false
        }
        
        $testDescription = "Testing for Allow FileRules based on FileName"
        $testName = "Standardized WDAC FileRules"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        $polAllowFileRules = $policyXml.SiPolicy.FileRules.Allow
        $found = @()
        foreach ($rule in $polAllowFileRules) {
            if ($rule.FileName) {
                $found += $rule.FileName
            }
        }
        if ($found.Count -eq 0) {
            Write-Pass
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Pass'
        } else {
            Write-Fail
            $result = $false
            foreach ($fileName in $found) {
                Write-Host "    FAILED: FileName property was used for '$($fileName)'" -ForegroundColor Gray
            }
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Fail'
        }
        
        $testDescription = "Testing for unsupported SigningScenarios"
        $testName = "Standardized WDAC SigningScenarios"
        Write-Host "  $testDescription... " -ForegroundColor White -NoNewLine
        $badSignScenario = @()
        $policyXml.SiPolicy.SigningScenarios.SigningScenario.Value | ForEach-Object {
            if (-not($PSItem -in @('12','131'))) {
                $badSignScenario += $PSItem
            }
        }
        if ($badSignScenario.Count -eq 0) {
            Write-Pass
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Pass'
        } else {
            Write-Fail -NoNewLine
            $result = $false
            Write-Host ", $($badSignScenario -join ',')" -ForegroundColor White
            Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Fail' -Data [string]($badSignScenario -join ',')
        }

        return $result
    }
    catch {
        Write-Host "[ERROR] $($PSItem.Exception.Message)" -ForegroundColor Red
        Add-XmlResultElement -ResultsFile $ResultsFile -Name $testName -Description $testDescription -Result 'Fail' -Data $PSItem.Exception.Message
        return $false
    }
}
#endregion Functions

#region Main

# Test for elevated only if needed
if (-not(Test-Elevated)) {
    throw "SBEBuild.ps1 requires elevated permissions"
}

# Import module
$helperModule = Join-Path $PSScriptRoot -ChildPath 'SBEBuildHelper.psm1'
Import-Module $helperModule -Force

# Constants
$RESULTS_XML_ROOT = 'SolutionBuilderExtension'
$ACTIONPLANNAME = '[SBE] Solution Builder Extension update plan'

# Output variables
$validate = $true
$disks = @()
$drivers = @()
$software = @()
$resultsFile = New-XmlFile -Root $RESULTS_XML_ROOT

# Default to verbose output
if (-not $PSBoundParameters.ContainsKey('Verbose')) {
    $VerbosePreference = [System.Management.Automation.ActionPreference]::Continue
}

# Set the script mode based on ParameterSetName
if ($PSCmdlet.ParameterSetName -eq 'Validate') {
    $mode = 'Validate'
} elseif ($PSCmdlet.ParameterSetName -eq 'Build') {
    $mode = 'Build'

    if ($null -ne $SupportedModels -and [System.String]::IsNullOrWhiteSpace($SupportedModelsXML.InnerXml)) {
        Write-Verbose "Will be using -SupportedModels '$SupportedModels' to generate SupportedModelsXML."

        $uniqueModels = @()
        $SupportedModelsXML = New-Xml -Root "SupportedModels"
        $xmlRoot = $SupportedModelsXML.SelectSingleNode("/SupportedModels")
        foreach ($supportedModel in $SupportedModels) {
            $model = $supportedModel -replace '[^a-zA-Z0-9]',''
            if ($uniqueModels -notcontains $model) {
                $xmlSubElement = $SupportedModelsXML.CreateElement('SupportedModel')
                $xmlSubElement.InnerText = $model
                $null = $xmlRoot.AppendChild($xmlSubELement)
                $uniqueModels += $model
            }
        }
        Write-Verbose "Found $($uniqueModels.Count) unique models in -SupportedModels."
        Write-Verbose "Generated SupportedModelsXML:`n$($SupportedModelsXML.InnerXml)"
    }
    elseif ($null -ne $SupportedModels -and -not [System.String]::IsNullOrWhiteSpace($SupportedModelsXML.InnerXml)) {
        throw "Both -SupportedModels and -SupportedModelsXML cannot be specified at the same time."
    }
    elseif ($null -eq $SupportedModels -and [System.String]::IsNullOrWhiteSpace($SupportedModelsXML.InnerXml)) {
        throw "Either -SupportedModels or -SupportedModelsXML must be specified."
    }
    else {
        Write-Verbose "Will be using -SupportedModelsXML specified by user '$($SupportedModelsXML.InnerXml)'."
    }

    if ($ReleaseType -like "*Release" -and ($null -eq $SupportedScenariosXML -or [System.String]::IsNullOrEmpty($SupportedScenariosXML.InnerXml) -or ($SupportedScenariosXML.SelectNodes("//Package")).Count -eq 0) ) {
        throw "Only 'Draft' ReleaseType packages can leave the -SupportedScenariosXML blank or use the default value that considers all scenarios supported.`nReleaseType packages MUST specify which scenarios they support (e.g. can install w/ SolutionUpdate X or as long as prior SBE is Y).`n See documentation for examples"
    }
    if ($ReleaseType -eq "Release") {
        if ([System.String]::IsNullOrEmpty($PriorReleaseManifest)) {
            throw "When building a 'Release' ReleaseType package the -PriorReleaseManifest must be specified."
        }
        if ((Test-Path -Path $PriorReleaseManifest) -eq $false) {
            throw "The specified -PriorReleaseManifest '$PriorReleaseManifest' file does not exist."
        }
    }
    if ($ReleaseType -ne "Release" -and (![System.String]::IsNullOrEmpty($PriorReleaseManifest))) {
        throw "A -PriorReleaseManifest should NOT be specfied for 'Draft' or 'FirstRelease' ReleaseType packages."
    }  
} else {
    throw "Unexpected ParameterSetName: '$($PSCmdlet.ParameterSetName)'"
}
Write-Host "Running '$($PSCmdlet.MyInvocation.MyCommand.Name)' in '$($mode)' mode" -ForegroundColor White

if ($mode -eq 'Build') {
    $Family = $Family.Trim()
    if ([string]::IsNullOrEmpty($Family)) {
        throw "Family parameter value must not be null or empty."
    } elseif ($Family.Length -gt 20) {
        throw "Family parameter value must contain 1 to 20 characters."
    }
    $Publisher = $Publisher.Trim().TrimStart()
    if ([string]::IsNullOrEmpty($Publisher)) {
        throw "Publisher parameter value must not be null or empty."
    } elseif ($Publisher.Length -gt 20) {
        throw "Publisher parameter value must contain 1 to 20 characters."
    }
    if ($Publisher -match "^\w+\s+\w+") {
        throw "Publisher should not contain whitespace in the middle (is used in URI and filenames)."
    }
    if ([System.String]::IsNullOrEmpty($PolicyVersion)) {
        if ($Version.Revision -ge 64Kb) {
            throw "Revision in -Version ($($Version.Revision)) is to large to be used in the WDAC policy. Please specify a value for -PolicyVersion to use instead."
        }
        $PolicyVersion = $Version
    }
    elseif ($Version -eq $PolicyVersion) {
        Write-Warning "It isn't necessary to specify -PolicyVersion as '$($PolicyVersion)' if it is the same value that is used for -Version."
    }
    else {
        Write-Host  "Will be using different -PolicyVersion '$($PolicyVersion)' and -Version '$($Version)'."
        Write-Warning "This will require either the WDAC PolicyName or PolicyId fields to be used to determine the original SBE source."
    }
    if ($Version -gt [System.Version]"4.1.0.0") {
        if ([string]::IsNullOrWhiteSpace($LicenseUri.OriginalString)) {
            throw "LicenseUri parameter value must not be null or empty."
        }
        if ($LicenseUri.IsAbsoluteUri -eq $False) {
            throw "LicenseUri parameter is not a valid URI."
        }
        $Copyright = $Copyright.Trim()
        if ([string]::IsNullOrEmpty($Copyright)) {
            throw "Copyright parameter value must not be null or empty."
        }
        if ([string]::IsNullOrWhiteSpace($PartnerProperties)) {
            throw "PartnerProperties value must be not be null or empty, but '{}' is acceptable if you have no properties needed for your SBE."
        }
        try {
            $jsonObject = $PartnerProperties | ConvertFrom-Json 
            Write-Verbose "PartnerProperties is a valid JSON string."
        }
        catch {
            throw "PartnerProperties value must be a valid JSON formatted string."
        }
        if ([string]::IsNullOrWhiteSpace($CredentialListSchema)) {
            throw "CredentialListSchema value must be not be null or empty, but '[]' is acceptable if you have no credentials needed for your SBE."
        }
        try {
            $jsonObject = $CredentialListSchema | ConvertFrom-Json 
            Write-Verbose "CredentialListSchema is a valid JSON string."
        }
        catch {
            throw "CredentialListSchema value must be a valid JSON formatted string."
        }
    }
}

# Ensure all input paths are literal paths
foreach ($inputPath in @('Path','ParentPath','SourcePath','TestPath')) {
    if ($PSBoundParameters.ContainsKey($inputPath)) {
        Write-Host "  Testing $inputPath $(Get-Variable -Name $inputPath -ValueOnly) exists... " -ForegroundColor White -NoNewLine
        try {
            $testPath = Get-Variable -Name $inputPath -ValueOnly
            if (-not [System.IO.Path]::IsPathRooted($testPath)) {
                $testPath = (Resolve-Path -Path $testPath -ErrorAction Stop).Path
                Set-Variable -Name $inputPath -Value $testPath
            }
            if (Test-Path -Path $testPath) {
                Write-Pass
                Write-Host "  $inputPath will use $testPath"
            } else {
                Write-Fail
                $validate = $false
            }
        } catch {
            Write-Fail
            $validate = $false
        }
    }
}

# In Build mode, ensure OutputPath exists
if ($validate -and ($mode -eq 'Build')) {
    if (-not (Test-Path -Path $OutputPath -PathType Container)) {
        Write-Host "Creating output path $OutputPath..."
        $null = New-Item -Path $OutputPath -ItemType Directory -Force -ErrorAction Stop
    }
    $OutputPath = Resolve-Path -Path $OutputPath
    Write-Host "  OutputPath will use $OutputPath"
}

# Validate required files are present
if ($validate) {
    Write-Host "Validating schema content..." -ForegroundColor White
    $files = @(
        'StorageDisks.xsd',
        'cipolicy.xsd',
        'sbeDiscoveryManifest.xsd',
        'sbeMetadata.xsd'
    )
    foreach ($file in $files) {
        $validate = (Test-Exists -Path $PSScriptRoot -FileName $file -ResultsFile $resultsFile -SkipTests $SkipTests) -and $validate
    }
}

# In Validate mode, test and expand the package files
if ($validate -and ($mode -eq 'Validate')) {
    # Test and expand the parent pacakge, if specified
    if ($PSBoundParameters.ContainsKey('ParentPath')) {
        $testParams = @{
            Path = $ParentPath
            ResultsFile = $resultsFile
            SkipTests = $SkipTests
        }
        $validate = (Test-SBEPackageFiles @testParams) -and $validate
        $files = Get-SBEPackageFiles -Path $ParentPath
        if ($validate) {
            $parentPackagePath = Expand-SBEPackage -Files $files
        }
    }

    # Test and expand the package to be validated
    if ($validate) {
        $validate = (Test-SBEPackageFiles -Path $Path -ResultsFile $resultsFile -SkipTests $SkipTests) -and $validate
        $files = Get-SBEPackageFiles -Path $Path

        if ($validate) {
            $packagePath = Expand-SBEPackage -Files $files
            $packageInfo = Get-SBEPackageInfo -PackagePath $Path

            # Set the version, family, publisher from the package being validated
            $Version = $packageInfo.Version
            Write-Host "Package Version read from XML manifest... " -ForegroundColor White -NoNewLine
            Write-Host $Version -ForegroundColor Green

            $policyFile = Join-Path -Path $packagePath -ChildPath "Configuration\CodeIntegrity\Policy.xml"
            [System.Xml.XmlDocument]$policyXml = Get-Content -Path $PolicyFile -Raw
            $PolicyVersion = $policyXml.SiPolicy.VersionEx
            Write-Host "WDAC Policy Version read from Policy.xml... " -ForegroundColor White -NoNewLine
            Write-Host $PolicyVersion -ForegroundColor Green

            $Family = $packageInfo.Family
            Write-Host "Package Family read from XML manifest... " -ForegroundColor White -NoNewLine
            Write-Host $Family -ForegroundColor Green

            $Publisher = $packageInfo.Publisher
            Write-Host "Package Publisher read from XML manifest... " -ForegroundColor White -NoNewLine
            Write-Host $Publisher -ForegroundColor Green

            $result = Test-BlockedFiles -Path $packagePath -ResultsFile $resultsFile -SkipTests $SkipTests -Test:$Test
            if ($true -ne $result) {
                $validate = $false
            }
        }
    }
}

# In Build mode, copy content from SourcePath
if ($validate -and ($mode -eq 'Build')) {
    $content = Get-SBESourceContent -Version $Version
    # Test source folder for unwanted content - warn only
    $exclude = @($content.Root.Name)
    $null = Test-UnwantedContent -Path $SourcePath -RelativePath '\' -Exclude $exclude -Type Warning -ResultsFile $ResultsFile
    # Test source folder for unwanted content in CAUPlugins folder - warn only
    Write-Host "     NOTE: Any extra content reported above will be excluded from the package." -ForegroundColor Yellow

    # Copy source folder to temporary working folder
    $packageFolders = @(($content.Root | Where-Object Type -eq 'Folder').Name)
    $packagePath = (New-TempFolder).FullName
    Write-Host "Copying SBE content folders to $packagePath..." -ForegroundColor White
    foreach ($packageFolder in $packageFolders) {
        $copyFolder = Join-Path -Path $SourcePath -ChildPath $packageFolder
        if (Test-Path -Path $copyFolder -PathType Container) {
            Write-Host "  Copying $packageFolder..."
            Copy-Item -Path $copyFolder -Destination $packagePath -Recurse
        }
    }
}

# Get SBE PowerShell modules so we can add/check signatures
$content = Get-SBEPowershellModules -Version $Version
$moduleFiles = @()
foreach ($item in $content.Module) {
    $modPath = Split-Path -Path $item.Path -Parent
    $moduleFiles += $item.Path
    foreach ($other in $item.OtherRequiredFiles) {
        $add = Join-Path -Path $modPath -ChildPath $other.Name
        $moduleFiles += $add
    }
}
# Add any NestedModules modules added to SolutionExtension.psd1
$solExtRelPath = "Configuration\SolutionExtension"
$solExtRoot = Join-Path -Path $packagePath -ChildPath $solExtRelPath
$solExtFileName = "SolutionExtension.psd1"
if ((Test-Path -Path $solExtRoot) -and (Test-Path -Path (Join-Path -Path $solExtRoot -ChildPath $solExtFileName))) {
    $modData = Import-PowerShellDataFile -Path (Join-Path -Path $solExtRoot -ChildPath $solExtFileName)
    foreach ($item in $modData.NestedModules) {
        if (-not [string]::IsNullOrWhiteSpace($item)) {
            $add = Join-Path -Path $solExtRelPath -ChildPath $item
            $moduleFiles += $add
        }
    }
}
else {
    $validate = $false
    Remove-Item -Path $packagePath -Force -Recurse
    throw "Failed to find a valid $solExtFileName file from SBE source contnet in '$($solExtRelPath)'."
}

# TODO : Revisit this doesn't make sense (why would we want to test sign something as part of validation?)
if ($validate -and $TestSigning) {
    # When TestSigning is specified, Create the test signing certificate, and sign OEM firmware update module if present
    $certificateName = 'TestSigning'
    $certificateStore = 'LocalMachine'
    Write-Host "Checking for existing test signing certificate..." -ForegroundColor White -NoNewLine
    if (
        $testSigningCertificate = Get-ChildItem -Path "Cert:\$certificateStore\My" | Where-Object {
            ($PSItem.Subject -eq "CN=$certificateName") -and
            ($PSItem.Issuer -eq "CN=$certificateName") -and
            ($PSItem.EnhancedKeyUsageList.FriendlyName -eq 'Code Signing') -and
            $PSItem.HasPrivateKey
        }
    ) {
        if ($testSigningCertificate.Count -gt 1) {
            throw "Duplicate test signing certificates found, please remove duplicates!"
        }
        if ($testSigningCertificate.NotAfter -le (Get-Date)) {
            throw "Test signing certificate has expired!"
        }
    } else {
        Write-Host " $certificateName certificate not found"
        # Create and trust the test signing certificate
        Write-Host "  Creating a test signing certificate..." -ForegroundColor White -NoNewLine
        $testSigningCertificate = New-SelfSignedCertificate -DnsName $certificateName -Type CodeSigningCert -CertStoreLocation "Cert:\$certificateStore\My" -KeyExportPolicy Exportable -NotAfter (Get-Date).AddYears(10)
        foreach ($storeName in @('TrustedPublisher','Root')) {
            $x509Store = New-Object System.Security.Cryptography.X509Certificates.X509Store($storeName,'LocalMachine')
            $x509Store.Open('ReadWrite')
            $x509Store.Add($testSigningCertificate)
            $x509Store.Dispose()
        }
    }
    Write-Host " $($testSigningCertificate.Thumbprint)" -ForegroundColor White
    
    $cauScriptPaths = @()
    if (Test-Path -Path (Join-Path -Path $packagePath -ChildPath "CAUPlugins")) {
        $cauScriptFiles = [array](Get-ChildItem -Path (Join-Path -Path $packagePath -ChildPath "CAUPlugins") -Filter "*UpdateScript.ps1")
        foreach ($cauScript in $cauScriptFiles.FullName) {
            $scriptRelativePath = $cauScript.replace($packagePath, "")
            Write-Host "Found CAU pre/post script at relative path $scriptRelativePath"
            $cauScriptPaths += $scriptRelativePath
        }
    }
    $testSignedModule = $false
    if ("Draft" -eq $ReleaseType) {
        # We only sign PowerShell files for draft builds
        foreach ($signFile in ($moduleFiles + $cauScriptPaths)) {
            $signFilePath = Join-Path -Path $packagePath -ChildPath $signFile
            # Only attempt to sign files that exist and are signable
            if ((Test-Path -Path $signFilePath) -and ((Get-Item -Path $signFilePath).Length -ge 4)) {
                # Only test sign the file if it is not already signed
                $authenticodeSignature = Get-AuthenticodeSignature -FilePath $signFilePath
                if (-not $authenticodeSignature.SignerCertificate) {
                    Write-Host "  Test signing $signFile..." -ForegroundColor White
                    $testSign = Set-AuthenticodeSignature -FilePath $signFilePath -Certificate $testSigningCertificate
                    if ($testSign.Status -ne 'Valid') {
                        throw "Failed signing $signFilePath with certificate $($testSigningCertificate.Thumbprint)"
                    }
                    $testSignedModule = $true
                }
            } else {
                Write-Host "  Test signing - [WARNING] unable to find '$($signFile)'" -ForegroundColor Yellow
            }
        }
    }
}

if ($validate -and ($mode -eq 'Validate' -or $ReleaseType -like "*Release")) {
    # The PowerShell modules should already have a valid signature and be trusted by WDAC policy
    $subsetPolicy = (New-TemporaryFile).FullName
    try {
        if ($SkipSignatureVerify.IsPresent) {
            Write-Host "Skipping provided SBE PowerShell signature verification. Not recommended for official builds!" -ForegroundColor Yellow
        }
        else {
            Write-Host "Validating PowerShell signatures are valid"
            foreach ($signFile in $moduleFiles) {
                $signFilePath = Join-Path -Path $packagePath -ChildPath $signFile
                if ((Test-Path -Path $signFilePath)) {

                    $authenticodeSignature = Get-AuthenticodeSignature -FilePath $signFilePath
                    if (-not $authenticodeSignature.SignerCertificate) {
                        throw "The '$signFilePath' file is not signed. Only 'Draft' packages can have unsigned files."
                    }
                    if ("Valid" -eq $authenticodeSignature.Status) {
                        Write-Host "$signFilePath signature appears to be valid."
                    }
                    elseif ($authenticodeSignature.StatusMessage.StartsWith("A certificate chain could not be built to a trusted root") -or $authenticodeSignature.StatusMessage.StartsWith("A certificate chain processed, but terminated in a root certificate which is not trusted")) {
                        Write-Warning "$signFilePath signature root cert not trusted - may work, but you must install root cert on every customer stamp!!!"
                    }
                    else {
                        throw "$signFilePath signature not valid.  Status='$($authenticodeSignature.Status)' StatusMessage='$($authenticodeSignature.StatusMessage)'"
                    }
                }
            }
        }

        if ($SkipWDACVerify.IsPresent) {
            Write-Host "Skipping provided SBE WDAC policy verification.  Not recommended for official builds!" -ForegroundColor Yellow
        }
        else {
            Write-Host "Generating new WDAC policy to compare with the SBE provided policy.  Will take several minutes..."
            $null = New-CIPolicy -Level Publisher -FilePath $subsetPolicy -UserPEs -Fallback Hash -ScanPath $packagePath -NoShadowCopy

            $missingPolicyEntries = @()

            # The new scan should not find any signers that aren't already in the SBE policy (its ok for SBE policy to trust more)
            $subsetPolicyXML = Import-XML -Path $subsetPolicy
            $subsetNs = New-Object Xml.XmlNamespaceManager $subsetPolicyXML.NameTable
            $subsetNs.AddNamespace("sipolicy", "urn:schemas-microsoft-com:sipolicy")
            $subsetPolicySigners = $subsetPolicyXML.SiPolicy.SelectNodes("//sipolicy:Signer", $subsetNs)

            $wdacPolicy = Join-Path -Path $packagePath -ChildPath "Configuration\CodeIntegrity\Policy.xml"
            $wdacXML = Import-XML -Path $wdacPolicy
            $ns = New-Object Xml.XmlNamespaceManager $wdacXML.NameTable
            $ns.AddNamespace("sipolicy", "urn:schemas-microsoft-com:sipolicy")

            foreach ($signer in $subsetPolicySigners) {
                $matchingEntries = $wdacXML.SiPolicy.SelectNodes("//sipolicy:Signer[@Name='$($signer.Name)']", $ns)
                $missingFromPolicy = $true
                Write-Host "Found count $($matchingEntries.Count) signer rules in policy for '$($signer.Name)'"
                foreach ($matchingEntry in $matchingEntries) {
                    if ($matchingEntry.CertRoot.Value -eq $signer.CertRoot.Value) {
                        Write-Host "$($signer.Name) signer is allowed by WDAC policy."
                        $missingFromPolicy = $false
                        break
                    }
                }
                if ($missingFromPolicy) {
                    $missingPolicyEntries += "$($signer.Name) signer not allowed by WDAC policy."
                }
            }

            # The new scan should not find any files that require a fallback hash that aren't already in the SBE policy
            $subsetPolicyFileRules = $subsetPolicyXML.SiPolicy.SelectNodes("//sipolicy:FileRules/Allow", $subsetNs)
            foreach ($allowFile in $subsetPolicyFileRules) {
                $allowFileName = "unknown"
                $matchingFileHashType = ""
                if ($allowFile.FriendlyName -match "(?<file>[^\s]+) (?<hashType>Hash.+)") {
                    $allowFileName = Split-Path -Path $Matches.file -Leaf
                    $allowFileHashType = $Matches.hashType
                }
                $matchingEntries = $wdacXML.SiPolicy.SelectNodes("//sipolicy:FileRules/Allow[@Hash='$($allowFile.Hash)']", $ns)
                $missingFromPolicy = $true
                Write-Host "Found count $($matchingEntries.Count) FileRules in policy for '$($allowFile.Hash)'"
                foreach ($matchingEntry in $matchingEntries) {
                    $matchingFileName = "unknown"
                    $matchingFileHashType = ""
                    if ($matchingEntry.FriendlyName -match "(?<file>[^\s]+) (?<hashType>Hash.+)") {
                        $matchingFileName = Split-Path -Path $Matches.file -Leaf
                        $matchingFileHashType = $Matches.hashType
                    }
                    if ($matchingFileName -eq $allowFileName) {
                        Write-Host "'$allowFileName' $allowFileHashType matches hash in policy"
                        $missingFromPolicy = $false
                        break
                    }
                }
                if ($missingFromPolicy) {
                    $missingPolicyEntries += "'$allowFileName' $allowFileHashType not allowed by WDAC policy."
                }            
            }

            if ($null -ne $missingPolicyEntries -and $missingPolicyEntries.Count -gt 0) {
                $msg = "Found $($missingPolicyEntries.Count) missing entries in WDAC policy"
                Write-Host "$($msg):" -ForegroundColor Red
                Write-Host ($missingPolicyEntries | Format-List | Out-String) -ForegroundColor Yellow
                throw $msg
            }
        }
    }
    catch {
        throw ("Failure evaluating WDAC policy for PowerShell module files. " + ($PSItem | Format-List | Out-String))
    }
    finally {
        $wdacXML = $null
        $subsetPolicyXML = $null
        [System.GC]::Collect()
        Write-Host "Removing $subsetPolicy... "
        Remove-Item -Path $subsetPolicy -Force 
    }
}

# In Build mode, create the custom action plan
if ($validate -and ($mode -eq 'Build')) {
    $customActionPlanParams = @{Path = $packagePath}
    New-CustomActionPlan @customActionPlanParams
}

# Get tests to be skipped for this specific package
if ($validate) {
    $skipTests = @()
    if ($Hotfix.IsPresent) {
        $skipTests += 'MetadataVersionFormat'
    }
}

# Validate the package content
if ($validate) {
    $testParams = @{
        Path = $packagePath
        Mode = $mode
        Function = $PSCmdlet.ParameterSetName
        ResultsFile = $resultsFile
        SkipTests = $skipTests
    }

    # Test required Powershell modules
    $validate = (Test-SBEPowershellModules -Path $packagePath -ResultsFile $ResultsFile -SkipTests $SkipTests -Version $Version) -and $validate
    
    if ($validate) {
        if ($mode -eq 'Validate') {
            $manifest = ($files | Where-Object {$PSItem.Name -like "SBE_Discovery*.xml"}).FullName
            $testParams.Add('SBEManifestPath', $manifest)
            $testParams.Add('SBEMetadataPath', ($files | Where-Object {$PSItem.Name -like "SBE_*.xml" -and $PSItem.FullName -ne $manifest}).FullName)
        }
        else {
            $tempSBEManifestPath = New-SBETempManifestFile
            $testParams.Add('SBEManifestPath',$tempSBEManifestPath)
            $tempSBEMetadataPath = New-SBETempMetadataFile
            $testParams.Add('SBEMetadataPath',$tempSBEMetadataPath)
        }
        
        if ($testSignedModule) {
            $testParams.Add('Thumbprint',$testSigningCertificate.Thumbprint)
        }
        
        $sourcePolicyFile = Join-Path -Path $packagePath  -ChildPath "Configuration\CodeIntegrity\Policy.xml"
        if ($PSCmdlet.ParameterSetName -eq 'Build') {
            $updatedCIPolicyFile = $null
            if ("Draft" -eq $ReleaseType) {
                $updatedCIPolicyFile = Get-StandardizedWDACPolicy -Publisher $Publisher -Family $Family -PolicyFile $sourcePolicyFile -PolicyVersion $PolicyVersion -SBEVersion $Version -TestSignCert $testSigningCertificate
            }
            else {
                $updatedCIPolicyFile = Get-StandardizedWDACPolicy -Publisher $Publisher -Family $Family -PolicyFile $sourcePolicyFile -PolicyVersion $PolicyVersion -SBEVersion $Version
            }
            if ($null -eq $updatedCIPolicyFile) {
                throw "Failed to standardize Policy.xml file"
            }
            Write-Host "  Updating Policy.xml with standardized content at $sourcePolicyFile... "
            Copy-Item -Path $updatedCIPolicyFile -Destination $sourcePolicyFile -Force
            Remove-Item -Path $updatedCIPolicyFile -Force
        }
        Write-Divider
        $validate = (Test-StandardizedWDACPolicy -Publisher $Publisher -Family $Family -PolicyFile $sourcePolicyFile -PolicyVersion $PolicyVersion -SBEVersion $Version -ResultsFile $resultsFile) -and $validate
        $validate = (Test-SBEPackageContent @testParams) -and $validate
    }
}

# Compare package to parent
if ($validate -and ($mode -eq 'Validate') -and $PSBoundParameters.ContainsKey('ParentPath')) {
    # TODO : Test-SBEParentPackage function needs to be tested before supported
    $validate = (Test-SBEParentPackage -Path $packagePath -ParentPath $parentPackagePath -ResultsFile $resultsFile -SkipTests $skipTests) -and $validate
}

# In Build mode, create the package and update metadata
if ($validate -and ($mode -eq 'Build')) {
    Write-Divider
    Write-Host "Creating SBE package..." -ForegroundColor White
    $packageName = "SBE_${Publisher}_$Family"
    $zipName = "${packageName}_${Version}.zip"
    $zipPath = Join-Path -Path $OutputPath -ChildPath $zipName
    Write-Host "  Creating $zipName (progress will not be displayed)..." -ForegroundColor White
    try {
        if (Test-Path -Path $zipPath) {
            Remove-Item -Path $zipPath -Force
        }
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [System.IO.Compression.ZipFile]::CreateFromDirectory($packagePath,$zipPath,0,$false)
    }
    catch {
        Write-Host "    Error creating zip: $($PSItem.Exception.Message)"
        throw $PSItem
    }
    $sbeManifestName = "SBE_Discovery_${Publisher}.xml"

    $sbeManifestOutputPath = Join-Path -Path $OutputPath -ChildPath $sbeManifestName
    if (Test-Path -Path $sbeManifestOutputPath) {
        Write-Host "  Deleting existing $sbeManifestName"
        Remove-Item -Path $sbeManifestOutputPath
    }
    Write-Host "  Reading $sbeManifestName..." -ForegroundColor White
    $sbeManifest = New-Object System.Xml.XmlDocument
    $sbeManifest.PreserveWhitespace = $true
    $xmlTextReader = New-Object System.Xml.XmlTextReader -ArgumentList $tempSBEManifestPath
    $sbeManifest.Load($xmlTextReader)
    $xmlTextReader.Close()
    $packageHash = (Get-FileHash -Path $zipPath -Algorithm SHA256).Hash
    [int]$packageSizeInMb = (Get-Item -Path $zipPath).Length / 1MB
    Write-Host "  Updating $sbeManifestName PackageHash..." -ForegroundColor White
    $sbeManifest.SelectSingleNode("//PackageHash").InnerText = $packageHash
    Write-Host "  Updating $sbeManifestName PackageSizeInMb..." -ForegroundColor White
    $sbeManifest.SelectSingleNode("//PackageSizeInMb").InnerText = $packageSizeInMb
    Write-XmlFile -Xml $sbeManifest -Path $sbeManifestOutputPath

    # Test minimum solution versions high enough for SBE version
    $validate = (Test-MinMaxSolutionVersion -SbeManifest $sbeManifest -ResultsFile $ResultsFile) -and $validate
   
    if ($validate) {
        # Test overlapping solution versions to inject
        $validate = (Test-OverlappingVersions -SbeManifest $sbeManifest -ResultsFile $ResultsFile) -and $validate

        # Also produce metadata file
        $tempSBEMetadataPath = New-SBETempMetadataFile
        $sbeMetadataName = "SBE_${Publisher}_${Family}_${Version}.xml"

        $sbeMetadataOutputPath = Join-Path -Path $OutputPath -ChildPath $sbeMetadataName
        if (Test-Path -Path $sbeMetadataOutputPath) {
            Write-Host "  Deleting existing $sbeMetadataName"
            Remove-Item -Path $sbeMetadataOutputPath
        }
        Copy-Item -Path $tempSBEMetadataPath -Destination $sbeMetadataOutputPath -Force
    }
}

# In Build mode, when TestSigning is specified, sign the metadata and export certificate
# TODO : revisit this say "in build mode" but we will enter into this block regardless of build vs validate mode
if ($validate -and $TestSigning.IsPresent) {
    $testSignSucceeded = $true
    Write-Host "  Signing $sbeManifestName with certificate $($testSigningCertificate.Thumbprint)"
    try {
        $sbeManifest = Set-XmlSignature -Xml $sbeManifest -Certificate $testSigningCertificate
    }
    catch {
        $testSignSucceeded = $false
        [string[]]$signError += $PSItem.Exception.Message
        Write-Host "    Test Signing failed" -ForegroundColor Red
    }
    $sbeMetadata = Import-Xml -Path $sbeMetadataOutputPath
    Write-Host "  Signing $sbeMetadataName with certificate $($testSigningCertificate.Thumbprint)"
    try {
        $sbeMetadata = Set-XmlSignature -Xml $sbeMetadata -Certificate $testSigningCertificate
    }
    catch {
        $testSignSucceeded = $false
        [string[]]$signError += $PSItem.Exception.Message
        Write-Host "    Test Signing failed" -ForegroundColor Red
    }
    if ($true -eq $testSignSucceeded) {
        Write-XmlFile -Xml $sbeManifest -Path $sbeManifestOutputPath
        Write-XmlFile -Xml $sbeMetadata -Path $sbeMetadataOutputPath
        
        $ciTempPath = New-TempFolder
        if ($PSBoundParameters.ContainsKey('TestPath')) {
            Write-Host "  Copying test folder $TestPath to generate Code Integrity test signing policy..." -ForegroundColor White
            $null = & robocopy.exe $TestPath $ciTempPath /e /NP /R:2 /W:10
        }
        Write-Host "  Exporting certificate $($testSigningCertificate.Thumbprint)..."
        $null = Export-Certificate -Cert $testSigningCertificate -FilePath (Join-Path -Path $OutputPath -ChildPath "TestSigning.cer")
    } else {
        Write-Host "`nSigning of XML file(s) failed with the following error(s):" -ForegroundColor Red
        $signError | ForEach-Object {
            Write-Host "`n" + $PSItem -ForegroundColor Red
        }
        Write-Host ""
        $validate = $false
        Remove-Item -Path $sbeManifestOutputPath -Force
        Remove-Item -Path $sbeMetadataOutputPath -Force
        Remove-Item -Path $zipPath -Force
    }
}

# Cleanup
Write-Divider
if ($packagePath -and (Test-Path -Path $packagePath -PathType Container)) {
    Write-Host "Removing $packagePath... "
    Remove-Item -Path $packagePath -Recurse -Force
}
if ($parentPackagePath -and (Test-Path -Path $parentPackagePath -PathType Container)) {
    Write-Host "Removing $parentPackagePath... "
    Remove-Item -Path $parentPackagePath -Recurse -Force
}
if ($tempSBEManifestPath -and (Test-Path -Path $tempSBEManifestPath)) {
    Write-Host "Removing $tempSBEManifestPath... "
    Remove-Item -Path $tempSBEManifestPath
}
if ($tempSBEMetadataPath -and (Test-Path -Path $tempSBEMetadataPath)) {
    Write-Host "Removing $tempSBEMetadataPath... "
    Remove-Item -Path $tempSBEMetadataPath
}

# Display final validation result
Write-Host ""
Write-Host "Overall validation result: " -ForegroundColor White -NoNewLine
Add-XmlRootAttribute -ResultsFile $resultsFile -Name 'Result' -Value $validate
if ($validate) {
    Write-Pass
} else {
    Write-Fail
}
Write-Host ""

# In Build mode, display package output locations
if ($validate -and ($mode -eq 'Build')) {
    $resultsXml = [System.Xml.XmlDocument](Get-Content -Path $resultsFile)
    if (-not [System.String]::IsNullOrEmpty($resultsXml.SelectNodes("//Test[@Result='Skip']"))) {
        Write-Host "NOTE: Some tests produced warnings, this package may be rejected for signing by Microsoft." -ForegroundColor Yellow
        Write-Host ""
    }
    Write-Host "SBE package files are saved in: " -ForegroundColor Yellow -NoNewLine
    Write-Host $OutputPath -NoNewLine -ForegroundColor White
    Write-Host " files: " -ForegroundColor Yellow -NoNewLine
    Write-Host "$($sbeManifestName), $($zipName)" -ForegroundColor White
    if ($TestSigning.IsPresent) {
        Write-Host "Test signing files are saved in: " -ForegroundColor Yellow -NoNewLine
        Write-Host $OutputPath -NoNewLine -ForegroundColor White
        Write-Host " files: " -ForegroundColor Yellow -NoNewLine
        Write-Host "TestSigning.cer" -ForegroundColor White
    }
    Write-Host ""
}

if (($ReturnResults.IsPresent)) {
    return $validate,$disks,$drivers,$software,$resultsFile
} else {
    if (-not $validate) {
        Write-Host "Results saved to file: " -ForegroundColor Yellow -NoNewLine
        Write-Host "'$($resultsFile)'`n" -ForegroundColor White
    }
}
#endregion Main

# SIG # Begin signature block
# MIIoRgYJKoZIhvcNAQcCoIIoNzCCKDMCAQExDzANBglghkgBZQMEAgEFADB5Bgor
# BgEEAYI3AgEEoGswaTA0BgorBgEEAYI3AgEeMCYCAwEAAAQQH8w7YFlLCE63JNLG
# KX7zUQIBAAIBAAIBAAIBAAIBADAxMA0GCWCGSAFlAwQCAQUABCCI1ODzcmUyFKuy
# FnCPWL0CvJ9cAXgWgkmJ6uhLcAsp46CCDXYwggX0MIID3KADAgECAhMzAAAEhV6Z
# 7A5ZL83XAAAAAASFMA0GCSqGSIb3DQEBCwUAMH4xCzAJBgNVBAYTAlVTMRMwEQYD
# VQQIEwpXYXNoaW5ndG9uMRAwDgYDVQQHEwdSZWRtb25kMR4wHAYDVQQKExVNaWNy
# b3NvZnQgQ29ycG9yYXRpb24xKDAmBgNVBAMTH01pY3Jvc29mdCBDb2RlIFNpZ25p
# bmcgUENBIDIwMTEwHhcNMjUwNjE5MTgyMTM3WhcNMjYwNjE3MTgyMTM3WjB0MQsw
# CQYDVQQGEwJVUzETMBEGA1UECBMKV2FzaGluZ3RvbjEQMA4GA1UEBxMHUmVkbW9u
# ZDEeMBwGA1UEChMVTWljcm9zb2Z0IENvcnBvcmF0aW9uMR4wHAYDVQQDExVNaWNy
# b3NvZnQgQ29ycG9yYXRpb24wggEiMA0GCSqGSIb3DQEBAQUAA4IBDwAwggEKAoIB
# AQDASkh1cpvuUqfbqxele7LCSHEamVNBfFE4uY1FkGsAdUF/vnjpE1dnAD9vMOqy
# 5ZO49ILhP4jiP/P2Pn9ao+5TDtKmcQ+pZdzbG7t43yRXJC3nXvTGQroodPi9USQi
# 9rI+0gwuXRKBII7L+k3kMkKLmFrsWUjzgXVCLYa6ZH7BCALAcJWZTwWPoiT4HpqQ
# hJcYLB7pfetAVCeBEVZD8itKQ6QA5/LQR+9X6dlSj4Vxta4JnpxvgSrkjXCz+tlJ
# 67ABZ551lw23RWU1uyfgCfEFhBfiyPR2WSjskPl9ap6qrf8fNQ1sGYun2p4JdXxe
# UAKf1hVa/3TQXjvPTiRXCnJPAgMBAAGjggFzMIIBbzAfBgNVHSUEGDAWBgorBgEE
# AYI3TAgBBggrBgEFBQcDAzAdBgNVHQ4EFgQUuCZyGiCuLYE0aU7j5TFqY05kko0w
# RQYDVR0RBD4wPKQ6MDgxHjAcBgNVBAsTFU1pY3Jvc29mdCBDb3Jwb3JhdGlvbjEW
# MBQGA1UEBRMNMjMwMDEyKzUwNTM1OTAfBgNVHSMEGDAWgBRIbmTlUAXTgqoXNzci
# tW2oynUClTBUBgNVHR8ETTBLMEmgR6BFhkNodHRwOi8vd3d3Lm1pY3Jvc29mdC5j
# b20vcGtpb3BzL2NybC9NaWNDb2RTaWdQQ0EyMDExXzIwMTEtMDctMDguY3JsMGEG
# CCsGAQUFBwEBBFUwUzBRBggrBgEFBQcwAoZFaHR0cDovL3d3dy5taWNyb3NvZnQu
# Y29tL3BraW9wcy9jZXJ0cy9NaWNDb2RTaWdQQ0EyMDExXzIwMTEtMDctMDguY3J0
# MAwGA1UdEwEB/wQCMAAwDQYJKoZIhvcNAQELBQADggIBACjmqAp2Ci4sTHZci+qk
# tEAKsFk5HNVGKyWR2rFGXsd7cggZ04H5U4SV0fAL6fOE9dLvt4I7HBHLhpGdE5Uj
# Ly4NxLTG2bDAkeAVmxmd2uKWVGKym1aarDxXfv3GCN4mRX+Pn4c+py3S/6Kkt5eS
# DAIIsrzKw3Kh2SW1hCwXX/k1v4b+NH1Fjl+i/xPJspXCFuZB4aC5FLT5fgbRKqns
# WeAdn8DsrYQhT3QXLt6Nv3/dMzv7G/Cdpbdcoul8FYl+t3dmXM+SIClC3l2ae0wO
# lNrQ42yQEycuPU5OoqLT85jsZ7+4CaScfFINlO7l7Y7r/xauqHbSPQ1r3oIC+e71
# 5s2G3ClZa3y99aYx2lnXYe1srcrIx8NAXTViiypXVn9ZGmEkfNcfDiqGQwkml5z9
# nm3pWiBZ69adaBBbAFEjyJG4y0a76bel/4sDCVvaZzLM3TFbxVO9BQrjZRtbJZbk
# C3XArpLqZSfx53SuYdddxPX8pvcqFuEu8wcUeD05t9xNbJ4TtdAECJlEi0vvBxlm
# M5tzFXy2qZeqPMXHSQYqPgZ9jvScZ6NwznFD0+33kbzyhOSz/WuGbAu4cHZG8gKn
# lQVT4uA2Diex9DMs2WHiokNknYlLoUeWXW1QrJLpqO82TLyKTbBM/oZHAdIc0kzo
# STro9b3+vjn2809D0+SOOCVZMIIHejCCBWKgAwIBAgIKYQ6Q0gAAAAAAAzANBgkq
# hkiG9w0BAQsFADCBiDELMAkGA1UEBhMCVVMxEzARBgNVBAgTCldhc2hpbmd0b24x
# EDAOBgNVBAcTB1JlZG1vbmQxHjAcBgNVBAoTFU1pY3Jvc29mdCBDb3Jwb3JhdGlv
# bjEyMDAGA1UEAxMpTWljcm9zb2Z0IFJvb3QgQ2VydGlmaWNhdGUgQXV0aG9yaXR5
# IDIwMTEwHhcNMTEwNzA4MjA1OTA5WhcNMjYwNzA4MjEwOTA5WjB+MQswCQYDVQQG
# EwJVUzETMBEGA1UECBMKV2FzaGluZ3RvbjEQMA4GA1UEBxMHUmVkbW9uZDEeMBwG
# A1UEChMVTWljcm9zb2Z0IENvcnBvcmF0aW9uMSgwJgYDVQQDEx9NaWNyb3NvZnQg
# Q29kZSBTaWduaW5nIFBDQSAyMDExMIICIjANBgkqhkiG9w0BAQEFAAOCAg8AMIIC
# CgKCAgEAq/D6chAcLq3YbqqCEE00uvK2WCGfQhsqa+laUKq4BjgaBEm6f8MMHt03
# a8YS2AvwOMKZBrDIOdUBFDFC04kNeWSHfpRgJGyvnkmc6Whe0t+bU7IKLMOv2akr
# rnoJr9eWWcpgGgXpZnboMlImEi/nqwhQz7NEt13YxC4Ddato88tt8zpcoRb0Rrrg
# OGSsbmQ1eKagYw8t00CT+OPeBw3VXHmlSSnnDb6gE3e+lD3v++MrWhAfTVYoonpy
# 4BI6t0le2O3tQ5GD2Xuye4Yb2T6xjF3oiU+EGvKhL1nkkDstrjNYxbc+/jLTswM9
# sbKvkjh+0p2ALPVOVpEhNSXDOW5kf1O6nA+tGSOEy/S6A4aN91/w0FK/jJSHvMAh
# dCVfGCi2zCcoOCWYOUo2z3yxkq4cI6epZuxhH2rhKEmdX4jiJV3TIUs+UsS1Vz8k
# A/DRelsv1SPjcF0PUUZ3s/gA4bysAoJf28AVs70b1FVL5zmhD+kjSbwYuER8ReTB
# w3J64HLnJN+/RpnF78IcV9uDjexNSTCnq47f7Fufr/zdsGbiwZeBe+3W7UvnSSmn
# Eyimp31ngOaKYnhfsi+E11ecXL93KCjx7W3DKI8sj0A3T8HhhUSJxAlMxdSlQy90
# lfdu+HggWCwTXWCVmj5PM4TasIgX3p5O9JawvEagbJjS4NaIjAsCAwEAAaOCAe0w
# ggHpMBAGCSsGAQQBgjcVAQQDAgEAMB0GA1UdDgQWBBRIbmTlUAXTgqoXNzcitW2o
# ynUClTAZBgkrBgEEAYI3FAIEDB4KAFMAdQBiAEMAQTALBgNVHQ8EBAMCAYYwDwYD
# VR0TAQH/BAUwAwEB/zAfBgNVHSMEGDAWgBRyLToCMZBDuRQFTuHqp8cx0SOJNDBa
# BgNVHR8EUzBRME+gTaBLhklodHRwOi8vY3JsLm1pY3Jvc29mdC5jb20vcGtpL2Ny
# bC9wcm9kdWN0cy9NaWNSb29DZXJBdXQyMDExXzIwMTFfMDNfMjIuY3JsMF4GCCsG
# AQUFBwEBBFIwUDBOBggrBgEFBQcwAoZCaHR0cDovL3d3dy5taWNyb3NvZnQuY29t
# L3BraS9jZXJ0cy9NaWNSb29DZXJBdXQyMDExXzIwMTFfMDNfMjIuY3J0MIGfBgNV
# HSAEgZcwgZQwgZEGCSsGAQQBgjcuAzCBgzA/BggrBgEFBQcCARYzaHR0cDovL3d3
# dy5taWNyb3NvZnQuY29tL3BraW9wcy9kb2NzL3ByaW1hcnljcHMuaHRtMEAGCCsG
# AQUFBwICMDQeMiAdAEwAZQBnAGEAbABfAHAAbwBsAGkAYwB5AF8AcwB0AGEAdABl
# AG0AZQBuAHQALiAdMA0GCSqGSIb3DQEBCwUAA4ICAQBn8oalmOBUeRou09h0ZyKb
# C5YR4WOSmUKWfdJ5DJDBZV8uLD74w3LRbYP+vj/oCso7v0epo/Np22O/IjWll11l
# hJB9i0ZQVdgMknzSGksc8zxCi1LQsP1r4z4HLimb5j0bpdS1HXeUOeLpZMlEPXh6
# I/MTfaaQdION9MsmAkYqwooQu6SpBQyb7Wj6aC6VoCo/KmtYSWMfCWluWpiW5IP0
# wI/zRive/DvQvTXvbiWu5a8n7dDd8w6vmSiXmE0OPQvyCInWH8MyGOLwxS3OW560
# STkKxgrCxq2u5bLZ2xWIUUVYODJxJxp/sfQn+N4sOiBpmLJZiWhub6e3dMNABQam
# ASooPoI/E01mC8CzTfXhj38cbxV9Rad25UAqZaPDXVJihsMdYzaXht/a8/jyFqGa
# J+HNpZfQ7l1jQeNbB5yHPgZ3BtEGsXUfFL5hYbXw3MYbBL7fQccOKO7eZS/sl/ah
# XJbYANahRr1Z85elCUtIEJmAH9AAKcWxm6U/RXceNcbSoqKfenoi+kiVH6v7RyOA
# 9Z74v2u3S5fi63V4GuzqN5l5GEv/1rMjaHXmr/r8i+sLgOppO6/8MO0ETI7f33Vt
# Y5E90Z1WTk+/gFcioXgRMiF670EKsT/7qMykXcGhiJtXcVZOSEXAQsmbdlsKgEhr
# /Xmfwb1tbWrJUnMTDXpQzTGCGiYwghoiAgEBMIGVMH4xCzAJBgNVBAYTAlVTMRMw
# EQYDVQQIEwpXYXNoaW5ndG9uMRAwDgYDVQQHEwdSZWRtb25kMR4wHAYDVQQKExVN
# aWNyb3NvZnQgQ29ycG9yYXRpb24xKDAmBgNVBAMTH01pY3Jvc29mdCBDb2RlIFNp
# Z25pbmcgUENBIDIwMTECEzMAAASFXpnsDlkvzdcAAAAABIUwDQYJYIZIAWUDBAIB
# BQCgga4wGQYJKoZIhvcNAQkDMQwGCisGAQQBgjcCAQQwHAYKKwYBBAGCNwIBCzEO
# MAwGCisGAQQBgjcCARUwLwYJKoZIhvcNAQkEMSIEIBMhQOmtCVynAACbDTlpt4Vc
# uS3us+zvqgYlFlmhrWaZMEIGCisGAQQBgjcCAQwxNDAyoBSAEgBNAGkAYwByAG8A
# cwBvAGYAdKEagBhodHRwOi8vd3d3Lm1pY3Jvc29mdC5jb20wDQYJKoZIhvcNAQEB
# BQAEggEAdzeiasGOlfO2GzzfHuE6wwewwiWkoD14bm3LOkDVqBUB1EWB72cRzMy/
# oxuohWk4PX8BRbHe36N1jOk1FovLpGik/5SU5jm6qID4lBHt1HmQPb8XMTTt1sy/
# GIaMiHxZGfQXdlv7KT1wRNZULsE1wrsnPn4SMqQowmi8V0DhWcc0CPAIcRbQFoji
# Y7NmQZYAgNmb6BKrHGFDYUwAFKDfQDZ0kNJ6gt3e1Z1LE1+fSsu6Aq5BSBDXP6+K
# DtmGSEsZmUh5OEOMwbNhjs4eHDWzLQk5pLwyk7vHsqUWEBjt/LdY/EnE3HIIVC4D
# Ne9lrF13NTZVl945CBQ10LIubLL1qqGCF7AwghesBgorBgEEAYI3AwMBMYIXnDCC
# F5gGCSqGSIb3DQEHAqCCF4kwgheFAgEDMQ8wDQYJYIZIAWUDBAIBBQAwggFaBgsq
# hkiG9w0BCRABBKCCAUkEggFFMIIBQQIBAQYKKwYBBAGEWQoDATAxMA0GCWCGSAFl
# AwQCAQUABCAJp+P2/NWpbgt8cEC/s+8caD1BBHv9MbtRqexLrx3L6gIGaKSBLaQe
# GBMyMDI1MDkwOTAyMzMyMC42MjhaMASAAgH0oIHZpIHWMIHTMQswCQYDVQQGEwJV
# UzETMBEGA1UECBMKV2FzaGluZ3RvbjEQMA4GA1UEBxMHUmVkbW9uZDEeMBwGA1UE
# ChMVTWljcm9zb2Z0IENvcnBvcmF0aW9uMS0wKwYDVQQLEyRNaWNyb3NvZnQgSXJl
# bGFuZCBPcGVyYXRpb25zIExpbWl0ZWQxJzAlBgNVBAsTHm5TaGllbGQgVFNTIEVT
# Tjo1OTFBLTA1RTAtRDk0NzElMCMGA1UEAxMcTWljcm9zb2Z0IFRpbWUtU3RhbXAg
# U2VydmljZaCCEf4wggcoMIIFEKADAgECAhMzAAAB9BdGhcDLPznlAAEAAAH0MA0G
# CSqGSIb3DQEBCwUAMHwxCzAJBgNVBAYTAlVTMRMwEQYDVQQIEwpXYXNoaW5ndG9u
# MRAwDgYDVQQHEwdSZWRtb25kMR4wHAYDVQQKExVNaWNyb3NvZnQgQ29ycG9yYXRp
# b24xJjAkBgNVBAMTHU1pY3Jvc29mdCBUaW1lLVN0YW1wIFBDQSAyMDEwMB4XDTI0
# MDcyNTE4MzA1OVoXDTI1MTAyMjE4MzA1OVowgdMxCzAJBgNVBAYTAlVTMRMwEQYD
# VQQIEwpXYXNoaW5ndG9uMRAwDgYDVQQHEwdSZWRtb25kMR4wHAYDVQQKExVNaWNy
# b3NvZnQgQ29ycG9yYXRpb24xLTArBgNVBAsTJE1pY3Jvc29mdCBJcmVsYW5kIE9w
# ZXJhdGlvbnMgTGltaXRlZDEnMCUGA1UECxMeblNoaWVsZCBUU1MgRVNOOjU5MUEt
# MDVFMC1EOTQ3MSUwIwYDVQQDExxNaWNyb3NvZnQgVGltZS1TdGFtcCBTZXJ2aWNl
# MIICIjANBgkqhkiG9w0BAQEFAAOCAg8AMIICCgKCAgEApwhOE6bQgC9qq4jJGX2A
# 1yoObfk0qetQ8kkj+5m37WBxDlsZ5oJnjfzHspqPiOEVzZ2y2ygGgNZ3/xdZQN7f
# 9A1Wp1Adh5qHXZZh3SBX8ABuc69Tb3cJ5KCZcXDsufwmXeCj81EzJEIZquVdV8ST
# lQueB/b1MIYt5RKis3uwzdlfSl0ckHbGzoO91YTKg6IExqKYojGreCopnIKxOvkr
# 5VZsj2f95Bb1LGEvuhBIm/C7JysvJvBZWNtrspzyXVnuo+kDEyZwpkphsR8Zvdi+
# s/pQiofmdbW1UqzWlqXQVgoYXbaYkEyaSh/heBtwj1tue+LcuOcHAPgbwZvQLksK
# aK46oktregOR4e0icsGiAWR9IL+ny4mlCUNA84F7GEEWOEvibig7wsrTa6ZbzuMs
# yTi2Az4qPV3QRkFgxSbp4R4OEKnin8Jz4XLI1wXhBhIpMGfA3BT850nqamzSiD5L
# 5px+VtfCi0MJTS2LDF1PaVZwlyVZIVjVHK8oh2HYG9T26FjR9/I85i5ExxmhHpxM
# 2Z+UhJeZA6Lz452m/+xrA4xrdYas5cm7FUhy24rPLVH+Fy+ZywHAp9c9oWTrtjfI
# KqLIvYtgJc41Q8WxbZPR7B1uft8BFsvz2dOSLkxPDLcXWy16ANy73v0ipCxAwUEC
# 9hssi0LdB8ThiNf/4A+RZ8sCAwEAAaOCAUkwggFFMB0GA1UdDgQWBBQrdGWhCtEs
# Pid1LJzsTaLTKQbfmzAfBgNVHSMEGDAWgBSfpxVdAF5iXYP05dJlpxtTNRnpcjBf
# BgNVHR8EWDBWMFSgUqBQhk5odHRwOi8vd3d3Lm1pY3Jvc29mdC5jb20vcGtpb3Bz
# L2NybC9NaWNyb3NvZnQlMjBUaW1lLVN0YW1wJTIwUENBJTIwMjAxMCgxKS5jcmww
# bAYIKwYBBQUHAQEEYDBeMFwGCCsGAQUFBzAChlBodHRwOi8vd3d3Lm1pY3Jvc29m
# dC5jb20vcGtpb3BzL2NlcnRzL01pY3Jvc29mdCUyMFRpbWUtU3RhbXAlMjBQQ0El
# MjAyMDEwKDEpLmNydDAMBgNVHRMBAf8EAjAAMBYGA1UdJQEB/wQMMAoGCCsGAQUF
# BwMIMA4GA1UdDwEB/wQEAwIHgDANBgkqhkiG9w0BAQsFAAOCAgEA3cHSDxJKUDsg
# acIfRX60ugODShsBqwtEURUbUXeDmYYSa5oFj34RujW3gOeCt/ObDO45vfpnYG5O
# S5YowwsFw19giCI6JV+ccG/qqM08nxASbzwWtqtorzQiJh9upsE4TVZeKYXmbyx7
# WN9tdbVIrCelVj7P6ifMHTSLt6BmyoS2xlC2cfgKPPA13vS3euqUl6zwe7GAhjfj
# NXjKlE4SNWJvdqgrv0GURKjqmamNvhmSJane6TYzpdDCegq8adlGH85I1EWKmfER
# b1lzKy5OMO2e9IkAlvydpUun0C3sNEtp0ehliT0Sraq8jcYVDH4A2C/MbLBIwikj
# wiFGQ4SlFLT2Tgb4GvvpcWVzBxwDo9IRBwpzngbyzbhh95UVOrQL2rbWHrHDSE3d
# gdL2yuaHRgY7HYYLs5Lts30wU9Ouh8N54RUta6GFZFx5A4uITgyJcVdWVaN0qjs0
# eEjwEyNUv0cRLuHWJBejkMe3qRAhvCjnhro7DGRWaIldyfzZqln6FsnLQ3bl+ZvV
# JWTYJuL+IZLI2Si3IrIRfjccn29X2BX/vz2KcYubIjK6XfYvrZQN4XKbnvSqBNAw
# IPY2xJeB4o9PDEFI2rcPaLUyz5IV7JP3JRpgg3xsUqvFHlSG6uMIWjwH0GQIIwrC
# 2zRy+lNZsOKnruyyHMQTP7jy5U92qEEwggdxMIIFWaADAgECAhMzAAAAFcXna54C
# m0mZAAAAAAAVMA0GCSqGSIb3DQEBCwUAMIGIMQswCQYDVQQGEwJVUzETMBEGA1UE
# CBMKV2FzaGluZ3RvbjEQMA4GA1UEBxMHUmVkbW9uZDEeMBwGA1UEChMVTWljcm9z
# b2Z0IENvcnBvcmF0aW9uMTIwMAYDVQQDEylNaWNyb3NvZnQgUm9vdCBDZXJ0aWZp
# Y2F0ZSBBdXRob3JpdHkgMjAxMDAeFw0yMTA5MzAxODIyMjVaFw0zMDA5MzAxODMy
# MjVaMHwxCzAJBgNVBAYTAlVTMRMwEQYDVQQIEwpXYXNoaW5ndG9uMRAwDgYDVQQH
# EwdSZWRtb25kMR4wHAYDVQQKExVNaWNyb3NvZnQgQ29ycG9yYXRpb24xJjAkBgNV
# BAMTHU1pY3Jvc29mdCBUaW1lLVN0YW1wIFBDQSAyMDEwMIICIjANBgkqhkiG9w0B
# AQEFAAOCAg8AMIICCgKCAgEA5OGmTOe0ciELeaLL1yR5vQ7VgtP97pwHB9KpbE51
# yMo1V/YBf2xK4OK9uT4XYDP/XE/HZveVU3Fa4n5KWv64NmeFRiMMtY0Tz3cywBAY
# 6GB9alKDRLemjkZrBxTzxXb1hlDcwUTIcVxRMTegCjhuje3XD9gmU3w5YQJ6xKr9
# cmmvHaus9ja+NSZk2pg7uhp7M62AW36MEBydUv626GIl3GoPz130/o5Tz9bshVZN
# 7928jaTjkY+yOSxRnOlwaQ3KNi1wjjHINSi947SHJMPgyY9+tVSP3PoFVZhtaDua
# Rr3tpK56KTesy+uDRedGbsoy1cCGMFxPLOJiss254o2I5JasAUq7vnGpF1tnYN74
# kpEeHT39IM9zfUGaRnXNxF803RKJ1v2lIH1+/NmeRd+2ci/bfV+AutuqfjbsNkz2
# K26oElHovwUDo9Fzpk03dJQcNIIP8BDyt0cY7afomXw/TNuvXsLz1dhzPUNOwTM5
# TI4CvEJoLhDqhFFG4tG9ahhaYQFzymeiXtcodgLiMxhy16cg8ML6EgrXY28MyTZk
# i1ugpoMhXV8wdJGUlNi5UPkLiWHzNgY1GIRH29wb0f2y1BzFa/ZcUlFdEtsluq9Q
# BXpsxREdcu+N+VLEhReTwDwV2xo3xwgVGD94q0W29R6HXtqPnhZyacaue7e3Pmri
# Lq0CAwEAAaOCAd0wggHZMBIGCSsGAQQBgjcVAQQFAgMBAAEwIwYJKwYBBAGCNxUC
# BBYEFCqnUv5kxJq+gpE8RjUpzxD/LwTuMB0GA1UdDgQWBBSfpxVdAF5iXYP05dJl
# pxtTNRnpcjBcBgNVHSAEVTBTMFEGDCsGAQQBgjdMg30BATBBMD8GCCsGAQUFBwIB
# FjNodHRwOi8vd3d3Lm1pY3Jvc29mdC5jb20vcGtpb3BzL0RvY3MvUmVwb3NpdG9y
# eS5odG0wEwYDVR0lBAwwCgYIKwYBBQUHAwgwGQYJKwYBBAGCNxQCBAweCgBTAHUA
# YgBDAEEwCwYDVR0PBAQDAgGGMA8GA1UdEwEB/wQFMAMBAf8wHwYDVR0jBBgwFoAU
# 1fZWy4/oolxiaNE9lJBb186aGMQwVgYDVR0fBE8wTTBLoEmgR4ZFaHR0cDovL2Ny
# bC5taWNyb3NvZnQuY29tL3BraS9jcmwvcHJvZHVjdHMvTWljUm9vQ2VyQXV0XzIw
# MTAtMDYtMjMuY3JsMFoGCCsGAQUFBwEBBE4wTDBKBggrBgEFBQcwAoY+aHR0cDov
# L3d3dy5taWNyb3NvZnQuY29tL3BraS9jZXJ0cy9NaWNSb29DZXJBdXRfMjAxMC0w
# Ni0yMy5jcnQwDQYJKoZIhvcNAQELBQADggIBAJ1VffwqreEsH2cBMSRb4Z5yS/yp
# b+pcFLY+TkdkeLEGk5c9MTO1OdfCcTY/2mRsfNB1OW27DzHkwo/7bNGhlBgi7ulm
# ZzpTTd2YurYeeNg2LpypglYAA7AFvonoaeC6Ce5732pvvinLbtg/SHUB2RjebYIM
# 9W0jVOR4U3UkV7ndn/OOPcbzaN9l9qRWqveVtihVJ9AkvUCgvxm2EhIRXT0n4ECW
# OKz3+SmJw7wXsFSFQrP8DJ6LGYnn8AtqgcKBGUIZUnWKNsIdw2FzLixre24/LAl4
# FOmRsqlb30mjdAy87JGA0j3mSj5mO0+7hvoyGtmW9I/2kQH2zsZ0/fZMcm8Qq3Uw
# xTSwethQ/gpY3UA8x1RtnWN0SCyxTkctwRQEcb9k+SS+c23Kjgm9swFXSVRk2XPX
# fx5bRAGOWhmRaw2fpCjcZxkoJLo4S5pu+yFUa2pFEUep8beuyOiJXk+d0tBMdrVX
# VAmxaQFEfnyhYWxz/gq77EFmPWn9y8FBSX5+k77L+DvktxW/tM4+pTFRhLy/AsGC
# onsXHRWJjXD+57XQKBqJC4822rpM+Zv/Cuk0+CQ1ZyvgDbjmjJnW4SLq8CdCPSWU
# 5nR0W2rRnj7tfqAxM328y+l7vzhwRNGQ8cirOoo6CGJ/2XBjU02N7oJtpQUQwXEG
# ahC0HVUzWLOhcGbyoYIDWTCCAkECAQEwggEBoYHZpIHWMIHTMQswCQYDVQQGEwJV
# UzETMBEGA1UECBMKV2FzaGluZ3RvbjEQMA4GA1UEBxMHUmVkbW9uZDEeMBwGA1UE
# ChMVTWljcm9zb2Z0IENvcnBvcmF0aW9uMS0wKwYDVQQLEyRNaWNyb3NvZnQgSXJl
# bGFuZCBPcGVyYXRpb25zIExpbWl0ZWQxJzAlBgNVBAsTHm5TaGllbGQgVFNTIEVT
# Tjo1OTFBLTA1RTAtRDk0NzElMCMGA1UEAxMcTWljcm9zb2Z0IFRpbWUtU3RhbXAg
# U2VydmljZaIjCgEBMAcGBSsOAwIaAxUAv+LZ/Vg0s17Xek4iG9R9c/7+AI6ggYMw
# gYCkfjB8MQswCQYDVQQGEwJVUzETMBEGA1UECBMKV2FzaGluZ3RvbjEQMA4GA1UE
# BxMHUmVkbW9uZDEeMBwGA1UEChMVTWljcm9zb2Z0IENvcnBvcmF0aW9uMSYwJAYD
# VQQDEx1NaWNyb3NvZnQgVGltZS1TdGFtcCBQQ0EgMjAxMDANBgkqhkiG9w0BAQsF
# AAIFAOxqBJEwIhgPMjAyNTA5MDkwMTQyNDFaGA8yMDI1MDkxMDAxNDI0MVowdzA9
# BgorBgEEAYRZCgQBMS8wLTAKAgUA7GoEkQIBADAKAgEAAgIURgIB/zAHAgEAAgIS
# +zAKAgUA7GtWEQIBADA2BgorBgEEAYRZCgQCMSgwJjAMBgorBgEEAYRZCgMCoAow
# CAIBAAIDB6EgoQowCAIBAAIDAYagMA0GCSqGSIb3DQEBCwUAA4IBAQCEq46ubS4B
# +DwkH42zzh66fNs7ZD1A4cxAaSZjJFzpOMR+Q2Mm3cie/ErrwK35p2uVnz/x1tZI
# CQ+qHUA9dRBFkhmPK6oey+NuGRFIbxwpctIaId4xApBEG+PNJPrcpnqJige5Tbr9
# 7MYesNgm8XFSwVZmV3XPL4okY+Re9n/S00rL9gOnJ0Pk3NzT/rVsbdhuUsmFSkgy
# dwmZZ9htMOPytw2cFTekEiCg23SES9ErgC6MHHBMGFTEwOkRrlQW0kkeRjy1AJK3
# bgxN6QURV1rCpxnBHFIFPb5qAujJ2vIwpDVu5/vWrjZPMjeWPW4G6+Aud9Esc96D
# HwjEHHzhB3uwMYIEDTCCBAkCAQEwgZMwfDELMAkGA1UEBhMCVVMxEzARBgNVBAgT
# Cldhc2hpbmd0b24xEDAOBgNVBAcTB1JlZG1vbmQxHjAcBgNVBAoTFU1pY3Jvc29m
# dCBDb3Jwb3JhdGlvbjEmMCQGA1UEAxMdTWljcm9zb2Z0IFRpbWUtU3RhbXAgUENB
# IDIwMTACEzMAAAH0F0aFwMs/OeUAAQAAAfQwDQYJYIZIAWUDBAIBBQCgggFKMBoG
# CSqGSIb3DQEJAzENBgsqhkiG9w0BCRABBDAvBgkqhkiG9w0BCQQxIgQgGor11kLi
# wz/e16AWaOd67MlAhg7dCoYR/V34Yo2CM0QwgfoGCyqGSIb3DQEJEAIvMYHqMIHn
# MIHkMIG9BCA/WMJ8biaT6njvkknB8Q7hSQIi8ys6vIBvZg60RBjWazCBmDCBgKR+
# MHwxCzAJBgNVBAYTAlVTMRMwEQYDVQQIEwpXYXNoaW5ndG9uMRAwDgYDVQQHEwdS
# ZWRtb25kMR4wHAYDVQQKExVNaWNyb3NvZnQgQ29ycG9yYXRpb24xJjAkBgNVBAMT
# HU1pY3Jvc29mdCBUaW1lLVN0YW1wIFBDQSAyMDEwAhMzAAAB9BdGhcDLPznlAAEA
# AAH0MCIEIFrEZ3VG5EuYIwtevBVvzyoL6UG8xDLqyllZDrzZO3gNMA0GCSqGSIb3
# DQEBCwUABIICAJkiqJwH+tYj85b5ME21s5/aaSsunZ0slhkJ1F1Hbc+XMEcgJiBI
# kXx+x0VcDmQVc0dYGxEJhG8/sVZoUDSTuUKLJQ5afTi4A6psjFdDL6ZiH2TdXPGo
# yr2KwHhw3ICOTO/g0KF4KV6vGucVSqROwR6dlsIiW8TnzOGzHQEykWzQWiHt2UJn
# Fp/oYz81/OcW1/AgCGGlfyvV6EyqIz5ohD5EH4/Kz8Jb1+DbeEXU7wOMiqQd2Yoh
# hZR1xzYzCQ+yZRZTNB68SZDk9AW4icMXgbTg0cuJ5H4qxVE83SjcI3D1/l0ghJKD
# VpkUPOcR6/Tnvv1V50geg0LI3c6Lppl+1iWfLLP0z8Srbks2oeYLTP5Znl9hAvXA
# zZf0VEHw4y9J+IMGiSehjSXzawD4lUbUq0ozJhrBTLxRRXgMMHt+G8tAjFvCh+9U
# dDAPFCJha6HP2INYBQQy6pCKQOPIWAqqYpIgzWMJrMmV4jcIHfPsX5YD6yrqAkot
# y12zhO2GzaHht2sC60X79uA+l2g/Il0JbC6lFBdT4V1QrQzSIucFg/2CFXk77hZD
# WRs2PqoSr9uSRAuGyZ02++1HdoSp1ienqPBvQzaA526iTbXxNXFeiGPt3us5dD82
# nlm8HjnStfFq8jWjP9tCBoebhpA08goZX4G0tEvow+IAjVOYc8hgWa0G
# SIG # End signature block
