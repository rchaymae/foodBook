import { Component } from '@angular/core';
import { FormsModule } from '@angular/forms';

@Component({
  selector: 'app-roles',
  imports: [FormsModule],
  templateUrl: './roles.html',
  styleUrl: './roles.css'
})
export class Roles {

  userId: number = 12309;
  userName: string = "chaymae";
  userEmail: string = "user@example.com";
  // Passwords must never be stored in the UI or displayed; only a masked placeholder is shown.
  readonly maskedPassword: string = "••••••••";
  //userProfilePic: object = ; TODO
  language: string="";


  sendRequest(){
    alert("request sent succesfuly");
  }
}
