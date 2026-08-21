$PBExportHeader$u_cb.sru
forward
global type u_cb from commandbutton
end type
end forward

global type u_cb from commandbutton
int Width=400
int Height=112
string Text=""
long BackColor=11233049
long TextColor=16777215
string FaceName="Segoe UI"
int TextSize=-10
int Weight=700
end type
global u_cb u_cb

forward prototypes
public subroutine of_set_style (string as_style)
end prototypes

type variables
string is_current_style = "primary"
end variables

event constructor;

nvo_design_standards lnvo
lnvo = create nvo_design_standards

this.Height = lnvo.of_get_control_height("button")

destroy lnvo

end event

public subroutine of_set_style (string as_style)

is_current_style = lower(as_style)

end subroutine

