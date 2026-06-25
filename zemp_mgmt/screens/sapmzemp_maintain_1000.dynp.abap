*&---------------------------------------------------------------------*
*& Dynpro Screen 1000 - Initial Mode Selection Screen
*& Program: SAPMZEMP_MAINTAIN
*&---------------------------------------------------------------------*
PROCESS BEFORE OUTPUT.
  MODULE status_1000.

PROCESS AFTER INPUT.
  MODULE exit_command AT EXIT-COMMAND.
  MODULE user_command_1000.

*&---------------------------------------------------------------------*
*& Screen Elements Table:
*& GV_MODE_REG (Radio Button)
*& GV_MODE_UPD (Radio Button)
*& GV_MODE_DEL (Radio Button)
*& GV_EMP_ID   (Input Field - ZEMP_MASTER-EMP_ID)
*&---------------------------------------------------------------------*
