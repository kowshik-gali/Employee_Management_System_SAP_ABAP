*&---------------------------------------------------------------------*
*& Include MZEMP_MAINTAINTOP
*& Description: Global Data Declarations for Module Pool
*&---------------------------------------------------------------------*
PROGRAM sapmzemp_maintain MESSAGE-ID zemp_msg.

*----------------------------------------------------------------------*
*       TABLES & WORK AREAS
*----------------------------------------------------------------------*
" Declare database tables to establish link with Dynpro screen fields
TABLES: zemp_master, zemp_dept.

" Declare OK_CODE to capture user actions on screens
DATA: ok_code     TYPE sy-ucomm,
      save_ok     TYPE sy-ucomm.

*----------------------------------------------------------------------*
*       SCREEN CONTROL VARIABLES (Screen 1000)
*----------------------------------------------------------------------*
DATA: gv_mode_reg TYPE abap_bool,
      gv_mode_upd TYPE abap_bool,
      gv_mode_del TYPE abap_bool,
      gv_emp_id   TYPE zemp_master-emp_id.

*----------------------------------------------------------------------*
*       GLOBAL STATE VARIABLES
*----------------------------------------------------------------------*
DATA: gv_action_mode TYPE char3, " 'REG', 'UPD', or 'DEL'
      gv_locked      TYPE abap_bool.
