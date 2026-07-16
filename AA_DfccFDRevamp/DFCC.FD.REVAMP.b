* @ValidationCode : MjoxNzY3NTUzODUwOkNwMTI1MjoxNzQzNTE1OTk5MDM1Okt1c2FseWE6LTE6LTE6MDowOmZhbHNlOk4vQTpSMjBfU1AzLjA6LTE6LTE=
* @ValidationInfo : Timestamp         : 01 Apr 2025 19:29:59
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
SUBROUTINE DFCC.FD.REVAMP
*-----------------------------------------------------------------------------
*Program Description: Attached as post routin to redemtionfee activity. When Charge is done in fastpath upliftment intrest adjustment and redeem will triggered.
*Purpose : Redeem FD after adjusting balance
*Author  : kusalya.wijesekara@sysenact.com
*EB API  : DFCC.FD.REVAMP
*Date    : 18/01/2025
*-----------------------------------------------------------------------------
*Modification History:-
*-----------------------------------------------------------------------------
  
    $USING EB.SystemTables
    $USING AA.ActivityCharges
    $USING EB.DataAccess
    $USING AA.Framework
    $USING AA.BalanceMaintenance
    $USING EB.OverrideProcessing
    $USING AA.PaymentSchedule
    $USING AA.Settlement
    $USING EB.Interface
    $USING EB.Foundation
    $USING EB.API
    $USING EB.TransactionControl
    
    $INSERT I_F.EB.DFCC.PARAMETER
     
    GOSUB INIT ; * Initializing variables
    GOSUB SELECTION ; * Selection of records
    GOSUB PROCESS ; * Starting the process
    
RETURN

*-----------------------------------------------------------------------------

*** <region name= INIT>
INIT:
*** <desc> </desc>
     
    Y.ARR.ID      = AA.Framework.getC_aalocarrid();* Get arrangement Id
    AA.ARR.ACT.ID = AA.Framework.getC_aalocarractivityid();* Get activity record Id
    Y.ACTIVITY.ID = AA.Framework.getC_aaloccurractivity();* Get activity
    Y.OVR         = EB.OverrideProcessing.getOveOverrideId();* Get override Id
    
    FN.AA.CRG.DET= 'F.AA.CHARGE.DETAILS'
    F.AA.CRG.DET = ''
    
    FN.AA.ARR.ACT= 'F.AA.ARRANGEMENT.ACTIVITY'
    F.AA.ARR.ACT = ''

    PARAMWTER.REC.NAME    = "DFCC.FD.UPLIFTMENT";* parameter record name
    
    FN.PARAM            = 'F.EB.DFCC.PARAMETER'
    
    EB.DataAccess.Opf(FN.AA.CRG.DET, F.AA.CRG.DET)
    EB.DataAccess.Opf(FN.AA.ARR.ACT, F.AA.ARR.ACT)



RETURN
*** </region>


*-----------------------------------------------------------------------------

*** <region name= SELECTION>
SELECTION:
*** <desc> </desc>
     
    EB.DataAccess.CacheRead(FN.PARAM, PARAMWTER.REC.NAME, PARAMETER.RECORD, ER);* get parameter record

    PARAMETER.FIELD       = PARAMETER.RECORD<EB.DP.PARAM.NAME>;*get values of parametername in parameter record
    PARAMETER.VALUE       = PARAMETER.RECORD<EB.DP.PARAM.VAL>;*get values of parameterval in parameter record
        
    LOCATE "INTEREST.ACTIVITY" IN PARAMETER.FIELD<1,1> SETTING POS THEN ;* locate interest activity in parameter record
        INTEREST.ACTIVITY = PARAMETER.VALUE<1,POS>
    END

    LOCATE "OFS.SOURCE" IN PARAMETER.FIELD<1,1> SETTING POS THEN ;* locate ofs.source in parameter record
        OFS.SOURCE.PR = PARAMETER.VALUE<1,POS>
    END
  
    LOCATE "REDEEM.ACTIVITY" IN PARAMETER.FIELD<1,1> SETTING POS THEN ;* locate activity to redeem in parameter record
        REDEEM.ACTIVITY = PARAMETER.VALUE<1,POS>
    END
    
    LOCATE "CHARGE.ACTIVITY" IN PARAMETER.FIELD<1,1> SETTING POS THEN ;* locate charge activity in parameter record
        CHARGE.ACTIVITY = PARAMETER.VALUE<1,POS>
    END
    
RETURN
*** </region>


*-----------------------------------------------------------------------------

*** <region name= PROCESS>
PROCESS:
*** <desc> </desc>

    AA.Framework.GetArrangement(Y.ARR.ID, REC.AA, RET.ERR)
    Y.ARR.START.DATE = REC.AA<AA.Framework.Arrangement.ArrStartDate>; * Get arrangement start date

    R.AA.AC.REC = AA.PaymentSchedule.AccountDetails.Read(Y.ARR.ID, ERR)
    Y.TOT.LAST.RENEW = R.AA.AC.REC<AA.PaymentSchedule.AccountDetails.AdLastRenewDate>
    NO.OF.RENEW.DT = DCOUNT(Y.TOT.LAST.RENEW,@VM)
    Y.LAST.RENEWAL.DATE = Y.TOT.LAST.RENEW<1,NO.OF.RENEW.DT>; * Get lastrenew date


    Y.FUNC = EB.SystemTables.getVFunction()
    Y.FUNC2 = AA.Framework.getC_aalocactivitystatus(); *Get activity status
    

    
    IF Y.FUNC NE 'R' THEN
        GOSUB CHECK.CHARGE ; *Check charge
    END
    

RETURN

*-----------------------------------------------------------------------------

*** <region name= CHECK.CHARGE>
CHECK.CHARGE:
*** <desc> </desc>

    IF Y.ACTIVITY.ID EQ CHARGE.ACTIVITY THEN; *Check whether charge is collected
        IF Y.FUNC EQ 'A' OR Y.FUNC2 EQ 'AUTH' THEN;; * Check if the record is authorised
            EB.DataAccess.FRead(FN.AA.ARR.ACT, AA.ARR.ACT.ID, REC.AA.ACT, FN.AA.ARR.ACT, ER.ACT)
            Y.OVERRIDE.ID.LIST = REC.AA.ACT<AA.Framework.ArrangementActivity.ArrActOverride>;* Get the overide in activity record
            Y.COUNT = DCOUNT(Y.OVERRIDE.ID.LIST,@VM)
            
            FOR REC.NO=1 TO Y.COUNT
                Y.OVR.VAL=TRIM(Y.OVERRIDE.ID.LIST<1,REC.NO>); * locate redemption fee in the overide
                Y.OVR.PROP = FIELD(Y.OVR.VAL,'}',3)
               
                IF Y.OVR.PROP EQ "REDEMPTIONFEE" THEN;* check if redemtionfee is available or not
                    Y.OVR.AMT = FIELD(Y.OVR.VAL,'}',4)
                    REC.NO = Y.COUNT
                END
            NEXT REC.NO

            Y.TODAY= EB.SystemTables.getToday()
            
            IF Y.LAST.RENEWAL.DATE NE Y.TODAY AND Y.ARR.START.DATE NE Y.TODAY THEN;* To check whether arrangement has a charge.
                IF Y.OVR.AMT EQ '' THEN;* Check if it has a charge or not
                    TRIGER.ACTIVITY = REDEEM.ACTIVITY; * Set redeem activity for the variable
                    GOSUB OFS.PROCESS;* Trigger ofs for redeem
                END ELSE
                    TRIGER.ACTIVITY = INTEREST.ACTIVITY; * Set interest activity for the variable
                    GOSUB OFS.PROCESS ; * Trigger ofs for interest adjustment
                END
            END ELSE
                TRIGER.ACTIVITY = REDEEM.ACTIVITY; * Set redeem activity for the variable
                GOSUB OFS.PROCESS;* Trigger ofs for redeem
            END
        END
    END

RETURN
*** </region>


*-----------------------------------------------------------------------------

*** <region name= OFS.PROCESS>
OFS.PROCESS:
*** <desc> </desc>

    R.REC = ""
    R.REC<AA.Framework.ArrangementActivity.ArrActArrangement> = Y.ARR.ID; * build activity record
    R.REC<AA.Framework.ArrangementActivity.ArrActActivity> = TRIGER.ACTIVITY
    R.REC<AA.Framework.ArrangementActivity.ArrActEffectiveDate> = EB.SystemTables.getToday()
            
    EB.Foundation.OfsBuildRecord('AA.ARRANGEMENT.ACTIVITY', 'I', 'PROCESS', 'AA.ARRANGEMENT.ACTIVITY,', "" ,"0" ,"", R.REC, Y.OFS.RECORD);* building the OFS.RECORD
    EB.Interface.OfsAddlocalrequest(Y.OFS.RECORD, "ADD", Error)
    

RETURN
*** </region>

END


