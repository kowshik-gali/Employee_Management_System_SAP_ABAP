*&---------------------------------------------------------------------*
*& Dynpro Screen 2000 - Employee Detail Screen
*& Program: SAPMZEMP_MAINTAIN
*&---------------------------------------------------------------------*
PROCESS BEFORE OUTPUT.
  MODULE status_2000.
  MODULE modify_screen_2000.

PROCESS AFTER INPUT.
  MODULE exit_command AT EXIT-COMMAND.
  MODULE user_command_2000.

*&---------------------------------------------------------------------*
*& Screen Elements Table (Group1 = 'DAT'):
*& ZEMP_MASTER-EMP_ID      (Input/Output - Key Field)
*& ZEMP_MASTER-FIRST_NAME  (Input/Output)
*& ZEMP_MASTER-LAST_NAME   (Input/Output)
*& ZEMP_MASTER-DEPT_ID     (Input/Output)
*& ZEMP_MASTER-DOB         (Input/Output)
*& ZEMP_MASTER-DATE_JOINED (Input/Output)
*& ZEMP_MASTER-STATUS      (Input/Output)
*&---------------------------------------------------------------------*
