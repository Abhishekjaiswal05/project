// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/**
 * @title Decentralized Freelance Marketplace
 * @dev A trustless platform for freelancers and clients to engage in project-based work
 */
contract DecentralizedFreelanceMarketplace {
    
    struct Project {
        uint256 id;
        address client;
        address freelancer;
        uint256 amount;
        string description;
        bool isCompleted;
        bool isPaid;
        uint256 createdAt;
        uint256 completedAt;
    }
    
    uint256 private projectCounter;
    mapping(uint256 => Project) public projects;
    mapping(address => uint256[]) public clientProjects;
    mapping(address => uint256[]) public freelancerProjects;
    
    event ProjectCreated(uint256 indexed projectId, address indexed client, uint256 amount, string description);
    event FreelancerAssigned(uint256 indexed projectId, address indexed freelancer);
    event ProjectCompleted(uint256 indexed projectId, address indexed freelancer);
    event PaymentReleased(uint256 indexed projectId, address indexed freelancer, uint256 amount);
    
    modifier onlyClient(uint256 _projectId) {
        require(projects[_projectId].client == msg.sender, "Only client can perform this action");
        _;
    }
    
    modifier onlyFreelancer(uint256 _projectId) {
        require(projects[_projectId].freelancer == msg.sender, "Only assigned freelancer can perform this action");
        _;
    }
    
    /**
     * @dev Create a new project and deposit payment in escrow
     * @param _description Description of the project requirements
     */
    function createProject(string memory _description) external payable returns (uint256) {
        require(msg.value > 0, "Payment amount must be greater than 0");
        require(bytes(_description).length > 0, "Description cannot be empty");
        
        projectCounter++;
        
        projects[projectCounter] = Project({
            id: projectCounter,
            client: msg.sender,
            freelancer: address(0),
            amount: msg.value,
            description: _description,
            isCompleted: false,
            isPaid: false,
            createdAt: block.timestamp,
            completedAt: 0
        });
        
        clientProjects[msg.sender].push(projectCounter);
        
        emit ProjectCreated(projectCounter, msg.sender, msg.value, _description);
        
        return projectCounter;
    }
    
    /**
     * @dev Assign a freelancer to a project
     * @param _projectId ID of the project
     * @param _freelancer Address of the freelancer to assign
     */
    function assignFreelancer(uint256 _projectId, address _freelancer) external onlyClient(_projectId) {
        require(_freelancer != address(0), "Invalid freelancer address");
        require(projects[_projectId].freelancer == address(0), "Freelancer already assigned");
        require(!projects[_projectId].isCompleted, "Project already completed");
        
        projects[_projectId].freelancer = _freelancer;
        freelancerProjects[_freelancer].push(_projectId);
        
        emit FreelancerAssigned(_projectId, _freelancer);
    }
    
    /**
     * @dev Mark project as completed and release payment to freelancer
     * @param _projectId ID of the project to complete
     */
    function completeAndPay(uint256 _projectId) external onlyClient(_projectId) {
        Project storage project = projects[_projectId];
        
        require(project.freelancer != address(0), "No freelancer assigned");
        require(!project.isCompleted, "Project already completed");
        require(!project.isPaid, "Payment already released");
        
        project.isCompleted = true;
        project.isPaid = true;
        project.completedAt = block.timestamp;
        
        uint256 amount = project.amount;
        address freelancer = project.freelancer;
        
        (bool success, ) = payable(freelancer).call{value: amount}("");
        require(success, "Payment transfer failed");
        
        emit ProjectCompleted(_projectId, freelancer);
        emit PaymentReleased(_projectId, freelancer, amount);
    }
    
    /**
     * @dev Get project details
     * @param _projectId ID of the project
     */
    function getProject(uint256 _projectId) external view returns (
        uint256 id,
        address client,
        address freelancer,
        uint256 amount,
        string memory description,
        bool isCompleted,
        bool isPaid,
        uint256 createdAt,
        uint256 completedAt
    ) {
        Project memory project = projects[_projectId];
        return (
            project.id,
            project.client,
            project.freelancer,
            project.amount,
            project.description,
            project.isCompleted,
            project.isPaid,
            project.createdAt,
            project.completedAt
        );
    }
    
    /**
     * @dev Get all projects created by a client
     * @param _client Address of the client
     */
    function getClientProjects(address _client) external view returns (uint256[] memory) {
        return clientProjects[_client];
    }
    
    /**
     * @dev Get all projects assigned to a freelancer
     * @param _freelancer Address of the freelancer
     */
    function getFreelancerProjects(address _freelancer) external view returns (uint256[] memory) {
        return freelancerProjects[_freelancer];
    }
    
    /**
     * @dev Get total number of projects
     */
    function getTotalProjects() external view returns (uint256) {
        return projectCounter;
    }
}
