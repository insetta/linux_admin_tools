#!/bin/bash
#
# Guided Usercreation
#
# Version: 2.3
#
# Created by: Zilahi Levente
#
# Last updated: 2025.07.28

#...............Declaring the colors............
BW='\033[1;37m' # Bold white color code ${BW}
RED='\033[0;31m'
GREEN='\033[0;32m'
LBLUE='\033[1;34m' #${LBLUE}
#NC='\033[1;37m' # Bold white color code
NC='\033[0m' # No Color
#..............................................


#Clearing the screen
clear

echo ""
echo -e "${NC}"
echo -e "|---------------------------------------------------------------|"
echo -e "|-----------------------${LBLUE}USERCREATE SCRIPT${NC}-----------------------|"
echo -e "|---------------------------------------------------------------|"
echo ""


#Asking if we should copy additional group memberships
while true; do
    echo -n -e "${NC}Do you wish to clone an existing user's group memberships? (${GREEN}y${NC}/${RED}n${NC}): ${LBLUE}" && read yn
    case $yn in
        [Yy]* )
            while true; do
                echo ""
                echo -n -e "${NC}Which user do you want to clone from? (username): ${LBLUE}" && read src
                if id "$src" &>/dev/null; then
                    break 2  # Exit both loops
                else
                    echo -e "${RED}User '$src' does not exist. Please try again.${NC}"
                fi
            done
            ;;
        [Nn]* )
            echo ""
            src=""
            break
            ;;
        * )
            echo -e "${BW}Please answer with ${GREEN}yes${NC} or ${RED}no${NC}."
            ;;
    esac
done


#If the source isn't empty, then we only copy the additional groups (not the user's own)
if [ -z "${src}" ]
then
        src_GROUPS=""
else
        src_GROUPS=$(id -Gn ${src} | sed "s/ /,/g" | sed -r 's/\<'${src}'\>\b,?//g')
fi

#Outputting the groups if there are some
if [ -z "${src_GROUPS}" ]; then
    echo ""
 else
        echo "" && echo -e "${BW}Reference user's groups:${GREEN} ${src_GROUPS} ${NC}"
fi

echo ""

# Username
# Loop until a non-empty and username is entered and check if entered username already exists
while [ -z "$USR" ]; do
    echo -n -e "${NC}Enter a username for the new user: ${LBLUE}" && read USR
    if [ -z "$USR" ]; then
        echo "" && echo -e "${RED}Username cannot be empty.${NC}"
    elif id "$USR" &>/dev/null; then
        echo "" && echo -e "${RED}Username '$USR' already exists. Please choose a different username.${NC}"
        USR=""  # Clear USR to stay in the loop
    fi
done

echo -e "${NC}"
#Getting the password for the new user

# Loop until a non-empty password is entered
# Ask if the user wants to set a password
echo -n -e "${NC}Do you want to set a password for the new user? (${GREEN}y${NC}/${RED}n${NC}): ${LBLUE}" && read yn
if [[ "$yn" =~ ^[Yy] ]]; then
    while [ -z "$PASS" ]; do
        echo -n -e "${NC}Password for the new user: " && read -s PASS
        echo ""
        if [ -z "$PASS" ]; then
            echo -e "${RED}Password cannot be empty.${NC}"
        else
            # Confirm password
            echo -n -e "${NC}Confirm password: " && read -s PASS_CONFIRM
            echo ""
            if [ "$PASS" != "$PASS_CONFIRM" ]; then
                echo -e "${RED}Passwords do not match. Please try again.${NC}"
                PASS=""
            fi
        fi
    done
else
    PASS=""
fi

echo ""
echo ""
echo -e "${GREEN}Creating user...${NC}"
echo ""

# Create the user
sudo useradd -s /bin/bash -m "${USR}"

# Set the user's password if provided
if [ -n "$PASS" ]; then
    echo "${USR}:${PASS}" | sudo chpasswd
fi

# Ask if password should be locked
while true; do
    echo -n -e "Do you want the password to be locked? (${GREEN}y${NC}/${RED}n${NC}): ${LBLUE}"; read  yn
    case $yn in
        [Yy]* ) passwd -l ${USR}; echo ""; echo -e "Password for ${BW}${USR}${GREEN} is now locked.${NC}"; break;;
        [Nn]* ) echo ""; break;;
        * ) echo -e "Please answer ${GREEN}yes${NC} or ${RED}no${NC}.";;
    esac
done

# Clearing the variables
PASS=""
PASS_CONFIRM=""

echo -e "${GREEN}User successfully created.${NC}"
echo ""

#Actually setting group memberships if there are some
if [ -z "${src_GROUPS}" ]
then
        echo "No additional groups, skipping..."
        echo ""
else
        echo "Setting additional group memberships..."
        echo ""
        usermod -a -G ${src_GROUPS} ${USR}
fi

#Account expiration
#echo "Setting account expiration..."
#chage ${USR}

echo "Setting up SSH authentication..."
echo ""
echo "Creating .ssh folder..."
echo ""
mkdir /home/${USR}/.ssh
echo ""

#Reading the SSH key
echo -e "${LBLUE}Please provide public key in OpenSSH format ${NC}(paste in the key or press ${RED}Enter to skip${NC}):"
read SSHKEY
echo ""
echo ${SSHKEY} > /home/${USR}/.ssh/authorized_keys
echo ""
echo -e "${GREEN}Setting ownerships...${NC}"
echo ""
echo "#########################################################"
chown -v -R ${USR}:${USR} /home/${USR}/.ssh
chmod -v 600 /home/${USR}/.ssh/authorized_keys
chmod -v 700 /home/${USR}/.ssh/
echo "#########################################################"
echo ""

#Adding user to ssh_users group?
while true; do
    echo -n -e "Do you wish to add the user to the ${LBLUE}ssh_users${NC} group? (${GREEN}y${NC}/${RED}n${NC}): ${LBLUE}"; read  yn
    case $yn in
        [Yy]* ) usermod -aG ssh_users ${USR}; echo ""; echo -e "${GREEN}User added to ssh_users group.${NC}"; break;;
        [Nn]* ) echo ""; break;;
        * ) echo -e "Please answer ${GREEN}yes${NC} or ${RED}no${NC}.";;
    esac
done
echo ""
echo -e "${NC}Checking if user exists..."
echo ""
id ${USR}
echo ""
echo -e "${BW}------------------${GREEN}User successfully created!${NC}---------------------"
echo ""
