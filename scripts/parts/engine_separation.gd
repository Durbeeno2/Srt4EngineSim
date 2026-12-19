## Inspection offsets in the local frame of the exploded engine groups.
## This is a display layout. Rods stay pinned to the live crank and valves
## stay with their springs, so the intermediate poses are not service steps.
static func adjust(child: Node3D, shift: Vector3, t: float) -> Vector3:
	var key := child.name
	if key == &"HeadGasket":
		# Between the deck dowels and valve heads, even at max valve lift.
		shift.y = -.202*t
	elif key == &"ThermostatFasteners":
		# Clear the back wall of the water box before the valve rises.
		shift.z -= .038*smoothstep(.045,.39,t)
	elif key == &"ThermostatOutletBolts":
		# Keep both studs above the outlet and below the lifted cap.
		shift.y += .034*minf(t/.81,1.0)
	elif key.begins_with("PistonOilJet"):
		# Preserve the original nozzle-to-skirt sequence with the longer
		# crank travel. At BDC the skirt starts only 6 mm above the jet.
		var travel: Vector3 = child.get_meta("explode")
		shift.y = travel.y*minf(t/.015,1.0)
		shift.z = travel.z*smoothstep(.015,.050,t)
	elif key in [&"PumpPickupSeat", &"Bedplate", &"GirdleFasteners", &"LowerMainShells"]:
		# Leave room for the entire rotating envelope below the block.
		shift.y -= .120*t
	elif key.begins_with("Balance"):
		shift.y -= .120*t
		if key == &"BalanceCarrierBolts":
			# Let the four long shanks clear the carrier before the
			# pickup reaches its final position under the bolt heads.
			shift.y -= .084*minf(t/.84,1.0)
	elif key.begins_with("Oil") and child.get_parent().name == &"block":
		# Keep pickup, pan, cooler and filter clear of the carrier screws.
		shift.y -= .150*t
		# Lift free of the threads before passing the flywheel-end collar ears.
		if key in [&"OilPanBolt06", &"OilPanBolt07"]:
			shift.x += .018 * smoothstep(.30, .39, t)
	return shift
