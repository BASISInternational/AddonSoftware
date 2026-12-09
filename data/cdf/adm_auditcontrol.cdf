[[ADM_AUDITCONTROL.ARNF]]
rem --- no GL Post rec exists for this process (but the process, in adm-19, does exist)
rem --- forward process alias and process program (one or the other will be blank) from adm-19 to glm-06

adm19_dev=fnget_dev("ADM_PROCDETAIL")
dim adm19a$:fnget_tpl$("ADM_PROCDETAIL")

read record (adm19_dev,key=firm_id$+callpoint!.getColumnData("ADM_AUDITCONTROL.PROCESS_ID")+
:	callpoint!.getColumnData("ADM_AUDITCONTROL.SEQUENCE_NO"),dom=*next)adm19a$
callpoint!.setColumnData("ADM_AUDITCONTROL.PROCESS_ALIAS",adm19a.dd_table_alias$)
callpoint!.setColumnData("ADM_AUDITCONTROL.PROCESS_PROGRAM",adm19a.program_name$)

callpoint!.setStatus("REFRESH")

[[ADM_AUDITCONTROL.BSHO]]
rem --- Open/Lock files
	num_files=2
	dim open_tables$[1:num_files],open_opts$[1:num_files],open_chans$[1:num_files],open_tpls$[1:num_files]
	open_tables$[1]="GLC_JOURNALCODE",open_opts$[1]="OTA"
	open_tables$[2]="ADM_AUDITCONTROL",open_opts$[2]="OTAN[2_]"

	gosub open_tables

	callpoint!.setDevObject("admAuditControl_dev",open_chans$[2])
	callpoint!.setDevObject("admAuditControl_tpl",open_tpls$[2])

[[ADM_AUDITCONTROL.GL_AUDIT.AVAL]]
rem --- Do NOT allow duplicate Journal ID when using Audit Numbers
	gl_audit$=callpoint!.getUserInput()
	if gl_audit$="Y" then
		callpoint!.setDevObject("journal_id",callpoint!.getColumnData("ADM_AUDITCONTROL.JOURNAL_ID"))
		gosub check_dup_journal_id

		if duplicate$<>"" then
			msg_id$="GL_DUP_JOURNAL_ID"
			dim msg_tokens$[1]
			msg_tokens$[1]=cvs(duplicate$,3)
			gosub disp_message

			callpoint!.setStatus("ABORT")
			break
		endif
	endif

[[ADM_AUDITCONTROL.JOURNAL_ID.AVAL]]
rem --- Don't allow inactive code
	glcJournalCode_dev=fnget_dev("GLC_JOURNALCODE")
	dim glcJournalCode$:fnget_tpl$("GLC_JOURNALCODE")
	journal_id_cd$=callpoint!.getUserInput()
	read record(glcJournalCode_dev,key=firm_id$+journal_id_cd$,dom=*next)glcJournalCode$
	if glcJournalCode.code_inactive$ = "Y"
		msg_id$="AD_CODE_INACTIVE"
		dim msg_tokens$[2]
		msg_tokens$[1]=cvs(glcJournalCode.journal_id$,3)
		msg_tokens$[2]=cvs(glcJournalCode.code_desc$,3)
		gosub disp_message
		callpoint!.setStatus("ABORT")
		break
	endif

rem --- Do NOT allow duplicate Journal ID when using Audit Numbers
	if callpoint!.getColumnData("ADM_AUDITCONTROL.GL_AUDIT")="Y" then
		callpoint!.setDevObject("journal_id",journal_id_cd$)
		gosub check_dup_journal_id

		if duplicate$<>"" then
			msg_id$="GL_DUP_JOURNAL_ID"
			dim msg_tokens$[1]
			msg_tokens$[1]=cvs(duplicate$,3)
			gosub disp_message

			callpoint!.setStatus("ABORT")
			break
		endif
	endif

[[ADM_AUDITCONTROL.<CUSTOM>]]
check_dup_journal_id: rem --- Do NOT allow duplicate Journal ID when using Audit Numbers
	process_id$=callpoint!.getColumnData("ADM_AUDITCONTROL.PROCESS_ID")
	journal_id$=callpoint!.getDevObject("journal_id")
	duplicate$=""

	admAuditControl_dev=num(callpoint!.getDevObject("admAuditControl_dev"))
	dim admAuditControl$:callpoint!.getDevObject("admAuditControl_tpl")
	read(admAuditControl_dev,key=firm_id$,dom=*next)
	while 1
		readrecord(admAuditControl_dev,end=*break)admAuditControl$
		if admAuditControl.firm_id$<>firm_id$ then break
		if admAuditControl.gl_audit$<>"Y" then continue
		if admAuditControl.process_id$=process_id$ then continue
		if admAuditControl.journal_id$=journal_id$ then
			duplicate$=admAuditControl.process_id$
			break
		endif
	wend

	return



