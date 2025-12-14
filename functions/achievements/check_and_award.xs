// Check streak-based achievements and award them if not already awarded
function "achievements/check_and_award" {
  input {
    // User id
    int user_id
  
    // Optional habit id related to streak (0 for global)
    int habit_id
  
    // Current streak length to evaluate
    int? streak?
  }

  stack {
    var $targets {
      value = [7, 30]
    }
  
    foreach ($targets) {
      each as $t {
        conditional {
          if ($input.streak >= $t) {
            var $ach_name {
              value = "streak_" ~ $t ~ "_habit_" ~ $input.habit_id
            }
          
            db.query achievements {
              where = $db.achievements.user_id == $input.user_id && $db.achievements.name == $ach_name
              return = {type: "exists"}
            } as $exists
          
            conditional {
              if ($exists == false) {
                db.add achievements {
                  data = {
                    user_id    : $input.user_id
                    name       : $ach_name
                    description: "Earned a " ~ $t ~ "-day streak for habit " ~ $input.habit_id
                    awarded_at : now
                    metadata   : {habitat: $input.habit_id, streak: $t}
                  }
                } as $new_ach
              }
            }
          }
        }
      }
    }
  }

  response = {ok: true}
}