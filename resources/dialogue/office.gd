extends Resource
## Dialogue Manager script. Keys resolve in the current locale when displayed.
const TEXT := """
~ elena_arrival
e61_name: e61_doctor
s5_andrey: e61_confirm
e61_name: e61_early
- e61_welcome
	e61_name: e61_thanks
	=> END
- e61_health
	e61_name: e61_stairs
	=> END
- e61_address
	e61_name: e61_referral
	=> END

~ intro
s5_mentor: s5_small
s5_andrey: s5_who
s5_mentor: s5_work
- s5_rest
	s5_andrey: s5_window
	=> END
- s5_verify
	if seen_watch
		s5_andrey: s5_compare
	else
		s5_andrey: s5_pages
	=> END

~ ledger
s5_andrey: s5_ledger_memory
=> END

~ photo
s5_andrey: s5_photo_memory
=> END

~ letter
s5_andrey: s5_letter_memory
=> END

~ notes
s5_andrey: s5_notes_memory
=> END

~ watch
s5_andrey: s5_watch_memory
=> END

~ mentor
s5_mentor: s5_breathe
=> END
"""
@export var voices: Dictionary[String, AudioStream] = {}
