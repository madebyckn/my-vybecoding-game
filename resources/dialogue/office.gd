extends Resource
## Dialogue Manager script. Keys resolve in the current locale when displayed.
const TEXT := """
~ elena_arrival
e61_name: e61_doctor
s5_andrey: e61_confirm
e61_name: e61_early
- e61_welcome
	s5_andrey: e61_welcome
	e61_name: e61_thanks
	=> END
- e61_health
	s5_andrey: e61_health
	e61_name: e61_stairs
	=> END
- e61_address
	s5_andrey: e61_address
	e61_name: e61_referral
	=> END

~ elena_open
e61_name: e62_warm
s5_andrey: e62_time
=> strings
~ elena_wary
e61_name: e62_wary
s5_andrey: e62_safe
e61_name: e62_secret
=> strings
~ strings
e61_name: e62_night
s5_andrey: e62_noise
e61_name: e62_keys
s5_mentor: e62_first
- e62_listen
	s5_andrey: e62_listen
	e61_name: e62_tune
- e62_room
	s5_andrey: e62_room
	e61_name: e62_alone
- e62_doubt
	s5_andrey: e62_doubt
	e61_name: e62_gone
s5_andrey: e62_lock
e61_name: e62_sold
s5_mentor: e62_second
e61_name: e62_brooch
- e62_gift
	s5_andrey: e62_gift
	e61_name: e62_sister
	e61_name: e62_rest
- e62_pincheck
	s5_andrey: e62_pincheck
	e61_name: e62_keep
s5_mentor: e62_third
s5_andrey: e62_offer
e61_name: e62_yes
=> END

~ intro
s5_mentor: s5_small
s5_andrey: s5_who
s5_mentor: s5_work
- s5_rest
	s5_andrey: s5_rest
	s5_andrey: s5_window
	=> END
- s5_verify
	s5_andrey: s5_verify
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
