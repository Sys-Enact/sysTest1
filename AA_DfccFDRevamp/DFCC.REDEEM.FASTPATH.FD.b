* @ValidationCode : Mjo0MzUwOTEyMjg6Q3AxMjUyOjE3NDM1MTYwNDYzNzc6S3VzYWx5YTotMTotMTowOjA6ZmFsc2U6Ti9BOlIyMF9TUDMuMDotMTotMQ==
* @ValidationInfo : Timestamp         : 01 Apr 2025 19:30:46
* @ValidationInfo : Encoding          : Cp1252
* @ValidationInfo : User Name         : Kusalya
* @ValidationInfo : Nb tests success  : N/A
* @ValidationInfo : Nb tests failure  : N/A
* @ValidationInfo : Rating            : N/A
* @ValidationInfo : Coverage          : N/A
* @ValidationInfo : Strict flag       : N/A
* @ValidationInfo : Bypass GateKeeper : false
* @ValidationInfo : Compiler Version  : R20_SP3.0
$PACKAGE AA_DfccFDReavamp
SUBROUTINE DFCC.REDEEM.FASTPATH.FD
*-----------------------------------------------------------------------------
*Program Description : TrigGer redeem activity when uplifting FD through fastpath
*Purpose : Triger redeem activity for the arrangment
*Author  : kusalya.wijesekara@sysenact.com
*EB API  : DFCC.REDEEM.FASTPATH.FD
*Date    : 30/12/2024
*-----------------------------------------------------------------------------
* Modification History :
*-----------------------------------------------------------------------------

*-----------------------------------------------------------------------------
  
    $USING AA.Framework
    $USING EB.DataAccess
    $USING EB.SystemTables
    $USING EB.Interface
    $USING EB.Foundation
    $INSERT I_F.EB.DFCC.PARAMETER
    
    GOSUB INIT ; * Initializing variables
    
    IF activityStatus EQ "AUTH" THEN
        GOSUB PROCESS ; * Starting the process
        GOSUB REDEEM ; * Triger ofs
    END

RETURN


*-----------------------------------------------------------------------------

*** <region name= INIT>
INIT:
*** <desc> </desc>

    arrangementId     = AA.Framework.getArrId();* Get arrangement
    activityStatus    = AA.Framework.getC_aalocactivitystatus();* Get activity record status
    systemDate        = EB.SystemTables.getToday() ;* Get system date
    
    OfsSource           = ""
    redeemActivity      = ""
    transactionId       = ""
    appName             = ""
    OfsFunction         =""
    process             = ""
    OfsSource           = ""
    noAuth              = ""
    redeemVersion       = ""
    ofsRecord           = ""
    Gtsmode             = ""
    parameterRecName    = "DFCC.FD.UPLIFTMENT";* PARAMETER
    
    FN.PARAM            = 'F.EB.DFCC.PARAMETER';
    
RETURN
*** </region>

 
*-----------------------------------------------------------------------------

*** <region name= PROCESS>
PROCESS:
*** <desc> </desc>

    EB.DataAccess.CacheRead(FN.PARAM, parameterRecName, parameterRec, Er);* get parameter record
    
    paramField       = parameterRec<EB.DP.PARAM.NAME>;*get values of parametername in parameter record
    paramValue       = parameterRec<EB.DP.PARAM.VAL>;*get values of parameterval in parameter record
        
    LOCATE "OFS.SOURCE" IN paramField<1,1> SETTING POS THEN ;* locate ofs.source in parameter record
        OfsSource = paramValue<1,POS>
    END
  
    LOCATE "REDEEM.ACTIVITY" IN paramField<1,1> SETTING POS THEN ;* locate activity to redeem in parameter record
        redeemActivity = paramValue<1,POS>
    END

    LOCATE "APP.NAME" IN paramField<1,1> SETTING POS THEN ;* locate appname in parameter record
        appName = paramValue<1,POS>
    END
    
    LOCATE "OFS.FUNCTION" IN paramField<1,1> SETTING POS  THEN ;* locate OfsFunction in parameter record
        OfsFunction = paramValue<1,POS>
    END
    
    LOCATE "PROCESS" IN paramField<1,1> SETTING POS THEN ;* locate process in parameter record
        process = paramValue<1,POS>
    END

    LOCATE "NO.AUTH" IN paramField<1,1> SETTING POS THEN ;* locate no auth for interest adjustment in parameter record
        noAuth = paramValue<1,POS>
    END
    
    LOCATE "REDEEM.VERSION" IN paramField<1,1> SETTING POS THEN ;* locate version for redeem in parameter record
        redeemVersion = paramValue<1,POS>
    END
  

RETURN
*** </region>


*-----------------------------------------------------------------------------

*** <region name= REDEEM>
REDEEM:
*** <desc> </desc>

    actAdjRec<AA.Framework.ArrangementActivity.ArrActActivity>      = redeemActivity; * bulild activity record
    actAdjRec<AA.Framework.ArrangementActivity.ArrActArrangement>   = arrangementId
    actAdjRec<AA.Framework.ArrangementActivity.ArrActEffectiveDate> = systemDate


    Ofsversion      = redeemVersion
    NoOfAuth        = noAuth


    EB.Foundation.OfsBuildRecord(appName, OfsFunction, process, Ofsversion, Gtsmode, NoOfAuth, transactionId, actAdjRec, ofsRecord); * triger ofs for redeem activity
    EB.Interface.OfsAddlocalrequest(ofsRecord, "ADD", Error)

RETURN
*** </region>

END



